#!/usr/bin/env bash
# .claude/hooks/test-on-edit.sh
# PostToolUse (Edit|MultiEdit|Write): run the tests related to the edited file (Jest or Vitest,
# per workspace) and report only a fresh pass->fail change or a failure to run.
set -uo pipefail

source "${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib/detect-package-manager.sh"

input="$(cat)"
file_path="$(echo "$input" | jq -r '.tool_input.file_path // empty')"
proj_dir="${CLAUDE_PROJECT_DIR:-.}"
max_files="${TEST_ON_EDIT_MAX_FILES:-25}"
export FORCE_COLOR=0 NO_COLOR=1   # keep ANSI codes out of what gets handed to Claude

[[ -z "$file_path" || ! -f "$file_path" ]] && exit 0
[[ "$file_path" == */node_modules/* ]] && exit 0
case "$file_path" in
  *.d.ts|*.d.mts|*.d.cts) exit 0 ;;   # declarations only: no runtime, no tests to run
  *.ts|*.tsx|*.js|*.jsx|*.mts|*.cts|*.mjs|*.cjs) ;;
  *) exit 0 ;;
esac
in_project "$file_path" || exit 0
proj_dir=$(project_root); file_path=$(abs_path "$file_path")   # canonical, like the runners report

pkg_root=$(find_package_root "$file_path") || exit 0

# --- Which runner does this workspace use? Vitest wins if both are present. ---
uses() {  # $1 = package dir, $2 = runner name
  local dir="$1" name="$2" deps
  deps=$(jq -r '[(.dependencies // {}), (.devDependencies // {})] | add | keys[]' "$dir/package.json" 2>/dev/null)
  case "$name" in
    vitest) grep -qx vitest <<< "$deps" || compgen -G "$dir/vitest.config.*" >/dev/null ;;
    jest)   grep -qxE 'jest|jest-expo' <<< "$deps" || compgen -G "$dir/jest.config.*" >/dev/null \
              || jq -e '.jest' "$dir/package.json" >/dev/null 2>&1 ;;
  esac
}
runner=""
for dir in "$pkg_root" "$proj_dir"; do
  if   uses "$dir" vitest; then runner=vitest; break
  elif uses "$dir" jest;   then runner=jest;   break
  fi
done
[[ -z "$runner" ]] && exit 0

esc=$'\033'   # BSD sed (macOS) doesn't understand \x1b, so pass a literal ESC
strip_ansi() { sed -E "s/${esc}\[[0-9;]*m//g" | cut -c1-300; }
emit() { jq -n --arg m "$1" '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $m}}'; }
rel_file="${file_path#"$proj_dir"/}"

# --- Over-selection guard (Jest can list related tests without running them). ---
# If the listing itself fails (broken Jest config), fall through: the real run below
# then reports the configuration problem instead of this hook going silent.
if [[ "$runner" == "jest" ]] \
   && listing=$(pm_exec "$pkg_root" jest --listTests --findRelatedTests "$file_path" 2>/dev/null); then
  related=$(grep -c '^/' <<< "$listing" || true)
  (( related == 0 )) && exit 0
  if (( related > max_files )); then
    emit "$rel_file is imported by $related test files (limit $max_files) — skipped the per-edit run. Test Gate Hook - TypeScript covers it at the end of the turn."
    exit 0
  fi
fi

# --- Run the related tests ---
report=$(mktemp); errlog=$(mktemp)
trap 'rm -f "$report" "$errlog"' EXIT   # extended below once the cache lock is held
case "$runner" in
  jest)   pm_exec "$pkg_root" jest --findRelatedTests "$file_path" --passWithNoTests \
            --json --outputFile="$report" >/dev/null 2>"$errlog" ;;
  vitest) pm_exec "$pkg_root" vitest related "$file_path" --run --passWithNoTests \
            --reporter=json --outputFile="$report" >/dev/null 2>"$errlog" ;;
esac

if ! jq -e '.testResults' "$report" >/dev/null 2>&1; then
  emit "The $runner run for $rel_file didn't start (config or environment problem, not a test result):"$'\n'"$(strip_ansi < "$errlog" | tail -n 20)"
  exit 0
fi

# Per test file: pass | fail | error | skip. "fail" = at least one assertion failed.
# "error" = the file failed without any failing assertion: it never got to run a test
# (import/syntax/setup failure) or a hook like afterAll threw. "skip" = every test skipped.
results=$(jq -r --arg root "$proj_dir/" '.testResults[] |
  [(.name | ltrimstr($root)),
   (if .status == "failed" or ((.message // "") != "" and .status != "passed") then
      (if ([.assertionResults[]? | select(.status == "failed")] | length) > 0 then "fail" else "error" end)
    elif ((.assertionResults // []) | length) > 0
         and ([.assertionResults[] | select(.status == "passed" or .status == "failed")] | length) == 0 then "skip"
    else "pass" end)] | @tsv' "$report")
[[ -z "$results" ]] && exit 0

cache="$proj_dir/.claude/hooks/state/ts-test-results-cache.json"
mkdir -p "$(dirname "$cache")"
# Parallel edits run this hook concurrently: serialize the cache's read-modify-write.
lock="$cache.lock"; got_lock=false
find "$lock" -maxdepth 0 -mmin +5 -exec rmdir {} \; 2>/dev/null
for _ in $(seq 1 40); do mkdir "$lock" 2>/dev/null && { got_lock=true; break; }; sleep 0.25; done
trap 'rm -f "$report" "$errlog"; $got_lock && rmdir "$lock" 2>/dev/null' EXIT
[[ -f "$cache" ]] || echo '{}' > "$cache"

# Did Claude write or change this test file (untracked, or differs from HEAD)? Only then
# can a failure with no recorded history be a deliberate red phase. Outside git: assume yes.
test_changed() {
  local s; s=$(git -C "$proj_dir" status --porcelain -- "$1" 2>/dev/null) || return 0
  [[ -n "$s" ]]
}

msg=""; details=""
while IFS=$'\t' read -r test_file status; do
  prev=$(jq -r --arg k "$test_file" '.[$k] // "unknown"' "$cache")
  failure=$(jq -r --arg root "$proj_dir/" --arg k "$test_file" \
    '.testResults[] | select((.name | ltrimstr($root)) == $k)
     | if ((.message // "") != "") then .message
       else ([.assertionResults[]? | select(.status == "failed") | .failureMessages[]?] | join("\n")) end' "$report" | strip_ansi | grep -v 'node_modules/' | head -n 25)
  case "$status" in
    error)
      msg+="- $test_file FAILED TO RUN (import/compile/setup error) — never an intentional TDD red phase."$'\n'
      details+="$failure"$'\n' ;;
    fail)
      if [[ "$prev" == "pass" && "$test_file" == "$rel_file" ]]; then
        # Claude edited the test file itself: a newly added failing case is a red phase.
        msg+="- $test_file was passing and fails after this edit to the test itself — expected if you just added a failing test (red phase); otherwise check it:"$'\n'
        details+="$failure"$'\n'
      elif [[ "$prev" == "pass" ]]; then
        msg+="- $test_file was passing and now fails — likely a regression from this edit."$'\n'
        details+="$failure"$'\n'
      elif [[ "$prev" == "unknown" ]] && ! test_changed "$test_file"; then
        # No history, and nobody has touched this test: it can't be a red phase Claude
        # started. Either it was already red or this edit broke it — show it once.
        msg+="- $test_file fails, and this hook has no earlier result for it — either it was already failing or this edit broke it:"$'\n'
        details+="$failure"$'\n'
      else
        msg+="- $test_file is still failing — expected if this is mid-TDD."$'\n'
      fi ;;
    skip)
      [[ "$prev" == "fail" || "$prev" == "error" ]] && msg+="- $test_file is now entirely skipped (was failing) — skipping a test doesn't fix it."$'\n' ;;
    pass)
      [[ "$prev" == "fail" || "$prev" == "error" ]] && msg+="- $test_file now passes (was failing)."$'\n' ;;
  esac
  tmp=$(mktemp)
  jq --arg k "$test_file" --arg v "$status" '.[$k] = $v' "$cache" > "$tmp" && mv "$tmp" "$cache"
done <<< "$results"

if [[ -n "$msg" ]]; then
  full="Related $runner tests for $rel_file:"$'\n'"$msg"
  [[ -n "${details//$'\n'/}" ]] && full+=$'\n'"$(echo "$details" | head -n 40)"
  emit "$full"
fi
exit 0
