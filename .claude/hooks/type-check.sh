#!/usr/bin/env bash
# .claude/hooks/type-check.sh
# PostToolUse (Edit|MultiEdit|Write): run tsc for the edited file's tsconfig and report
# type errors this edit introduced — in this file or anywhere it ripples to.
set -uo pipefail

source "${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib/detect-package-manager.sh"

input="$(cat)"
file_path="$(echo "$input" | jq -r '.tool_input.file_path // empty')"
proj_dir="${CLAUDE_PROJECT_DIR:-.}"

[[ -z "$file_path" || ! -f "$file_path" ]] && exit 0
[[ "$file_path" == */node_modules/* ]] && exit 0
in_project "$file_path" || exit 0
# Canonical paths, so they compare cleanly with find_up's result and tsc's file lists.
proj_dir=$(project_root); file_path=$(abs_path "$file_path")
case "$file_path" in
  *.ts|*.tsx|*.mts|*.cts) ;;
  *) exit 0 ;;   # .graphql edits belong to GraphQL Schema Check Hook (it runs tsc after codegen)
esac

tsconfig=$(find_up "$file_path" tsconfig.json) || exit 0

# Solution-style tsconfig ("files": [] + "references", the Vite / Nx / project-references
# layout): `tsc -p` on it checks nothing, so pick the referenced project whose program
# actually contains the edited file. Only costs extra when the tsconfig has references.
if refs=$(pm_exec "$(dirname "$tsconfig")" tsc -p "$tsconfig" --showConfig 2>/dev/null \
            | jq -r '.references[]?.path' 2>/dev/null) && [[ -n "$refs" ]] \
   && ! pm_exec "$(dirname "$tsconfig")" tsc -p "$tsconfig" --listFilesOnly 2>/dev/null | grep -qxF "$file_path"; then
  while IFS= read -r ref; do
    ref="$(dirname "$tsconfig")/$ref"; [[ -d "$ref" ]] && ref="$ref/tsconfig.json"
    [[ -f "$ref" ]] || continue
    if pm_exec "$(dirname "$ref")" tsc -p "$ref" --listFilesOnly 2>/dev/null | grep -qxF "$file_path"; then
      tsconfig="$ref"; break
    fi
  done <<< "$refs"
fi

ts_dir=$(dirname "$tsconfig")
rel_ts="${ts_dir#"$proj_dir"}"; rel_ts="${rel_ts#/}"
ts_name=$(basename "$tsconfig" .json); [[ "$ts_name" == tsconfig ]] && ts_name="" # tsconfig.app.json -> "tsconfig.app"
slug=$(echo "${rel_ts:-root}${ts_name:+-$ts_name}" | tr -c 'A-Za-z0-9\n' '_')

state_dir="$proj_dir/.claude/hooks/state"
mkdir -p "$state_dir"
baseline="$state_dir/tsc-baseline-$slug.txt"
buildinfo="$state_dir/tsc-$slug.tsbuildinfo"
lock="$state_dir/tsc-$slug.lock"

# One tsc run per tsconfig at a time — Claude can issue parallel edits, and two
# runs would race on the same buildinfo and baseline files.
find "$lock" -maxdepth 0 -mmin +5 -exec rmdir {} \; 2>/dev/null   # stale lock from a killed run
got_lock=false
for _ in $(seq 1 120); do mkdir "$lock" 2>/dev/null && { got_lock=true; break; }; sleep 0.5; done
# Only remove the lock if this run took it; after a 60s wait, run anyway without it.
$got_lock && trap 'rmdir "$lock" 2>/dev/null' EXIT INT TERM

output=$(pm_exec "$ts_dir" tsc --noEmit --pretty false --incremental \
           --tsBuildInfoFile "$buildinfo" -p "$tsconfig" 2>&1)
code=$?

# tsc prints one "file(line,col): error TSxxxx: message" line per error.
error_lines=$(echo "$output" | grep -E '^[^ ].*\([0-9]+,[0-9]+\): error TS[0-9]+: ' || true)

if [[ $code -ne 0 && -z "$error_lines" ]]; then
  jq -n --arg tail "$(echo "$output" | tail -n 20)" '{hookSpecificOutput: {hookEventName: "PostToolUse",
    additionalContext: ("Type check could not run (tsc failed before reporting any type errors — check tsconfig / that typescript is installed):\n" + $tail)}}'
  exit 0
fi

# Comparison key = project-relative file + code + message, WITHOUT line/column,
# so an edit that only shifts lines doesn't make old errors look new.
to_keys() {
  sed -E 's/^(.*)\([0-9]+,[0-9]+\): error (TS[0-9]+): (.*)$/\1|\2|\3/' \
    | while IFS= read -r k; do [[ -n "$k" ]] && echo "${rel_ts:+$rel_ts/}$k"; done | sort
}
current=$(echo "$error_lines" | to_keys)
rel_file="${file_path#"$proj_dir"/}"
# tsc prints paths relative to ts_dir; match the edited file's path exactly at line start
# (a plain substring match would also count src/foo/src/a.ts for src/a.ts).
file_in_ts="${file_path#"$ts_dir"/}("
only_this_file() { awk -v p="$file_in_ts" 'index($0, p) == 1'; }
in_file=$(echo "$error_lines" | only_this_file | grep -c . || true)

if [[ ! -f "$baseline" ]]; then
  # First run for this tsconfig: nothing to compare against. Report only this file's
  # errors — the rest of the project's pre-existing errors become the baseline.
  echo "$current" > "$baseline"
  if (( in_file > 0 )); then
    shown=$(echo "$error_lines" | only_this_file | head -n 30)
    others=$(( $(echo "$current" | grep -c . || true) - in_file ))
    jq -n --arg f "$rel_file" --arg e "$shown" --arg o "$others" '{hookSpecificOutput: {hookEventName: "PostToolUse",
      additionalContext: ("Type errors in " + $f + " (first type-check run, no baseline yet; " + $o + " other pre-existing error(s) in this project not shown):\n" + $e)}}'
  fi
  exit 0
fi

new_keys=$(comm -13 "$baseline" <(echo "$current") | grep . || true)
fixed_count=$(comm -23 "$baseline" <(echo "$current") | grep -c . || true)
echo "$current" > "$baseline"

msg=""
if [[ -n "$new_keys" ]]; then
  # Map new keys back to the full tsc lines (with line numbers) for display.
  shown=""
  while IFS= read -r line; do
    k=$(echo "$line" | to_keys)
    grep -qxF "$k" <<< "$new_keys" && shown+="$line"$'\n'
  done <<< "$error_lines"
  n_new=$(echo "$new_keys" | grep -c .)
  msg="This edit to $rel_file introduced $n_new new type error(s) (including any in files that depend on it):"$'\n'"$(echo "$shown" | head -n 30)"
elif (( in_file > 0 )); then
  msg="$rel_file still has $in_file pre-existing type error(s); nothing new was introduced by this edit."
fi
(( fixed_count > 0 )) && msg="${msg:+$msg$'\n'}This edit cleared $fixed_count type error(s)."

if [[ -n "$msg" ]]; then
  jq -n --arg m "$msg" '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $m}}'
fi
exit 0
