#!/usr/bin/env bash
# .claude/hooks/test-gate-ts.sh [--full | --baseline]   (renamed from test-gate.sh; builds in frontend/)
# Stop / SubagentStop: block finishing while typecheck or tests are red.
# Default    = only workspaces changed vs origin/main plus their dependents.
# --full     = every workspace, plus the test:int integration suites.
# --baseline = (run by the overnight launcher, not as a hook) record which
#              workspace:script pairs are ALREADY red, so the gate only blocks on new ones.
set -uo pipefail

# ${CLAUDE_PROJECT_DIR:-.}: a bare $CLAUDE_PROJECT_DIR under set -u would crash, and a crashed
# Stop hook is a non-blocking error, i.e. the gate silently passes.
source "${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib/detect-package-manager.sh"
# The journal and the retry policy come from Overnight Mode Hook. If they're missing, the
# gate must not silently pass red (a "command not found" from gate_should_block reads as
# "give up"): fall back to a no-op journal and a block-once policy, and say so.
lib="${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib"
# shellcheck disable=SC1091
source "$lib/run-journal.sh" 2>/dev/null \
  || { journal_init() { :; }; journal() { :; }; is_overnight() { false; }; }
# shellcheck disable=SC1091
if ! source "$lib/stop-gate.sh" 2>/dev/null; then
  gate_should_block() { [[ "$(jq -r '.stop_hook_active // false' <<< "$input" 2>/dev/null)" != true ]]; }
  gate_passed() { :; }
  gate_block_hint() { echo "Fix it and try to finish again. (lib/stop-gate.sh from Overnight Mode Hook isn't installed, so this gate blocks only once per stop: install it for the retry/give-up policy.)"; }
fi

mode="scoped"
case "${1:-}" in --full) mode="full" ;; --baseline) mode="baseline" ;; esac
requested="$mode"   # mode can widen to "full" below; test:int only runs when asked for
input=""; [[ "$mode" != "baseline" ]] && input=$(cat)
journal_init "$input"
# Retry/give-up state is per gate name: keep the SubagentStop --full gate separate, so a
# --full give-up (e.g. test:int with Postgres down) can't switch off the scoped Stop gate.
gate_name="test-gate-ts"; [[ "$mode" == "full" ]] && gate_name="test-gate-ts-full"

# --- Time budget ---
# Claude Code kills a hook at its timeout, and a killed Stop hook is a non-blocking error:
# Claude stops and nothing is journaled. So the real work runs in a child with its own
# process group, and this parent stops it (npm/jest/tsc grandchildren included) before the
# hook timeout and journals that the tree couldn't be checked. Portable: macOS has no
# coreutils `timeout`. Keep TEST_GATE_BUDGET ~30s under the registered timeout.
if [[ -z "${TEST_GATE_CHILD:-}" && "$mode" != "baseline" ]]; then
  if [[ "$mode" == "full" ]]; then budget="${TEST_GATE_BUDGET:-570}"; else budget="${TEST_GATE_BUDGET:-270}"; fi
  set -m   # background job gets its own process group
  TEST_GATE_CHILD=1 bash "${BASH_SOURCE[0]}" "$@" <<< "$input" &
  pid=$!; set +m; waited=0
  while kill -0 "$pid" 2>/dev/null; do
    if (( waited >= budget )); then
      kill -TERM -- -"$pid" 2>/dev/null; sleep 2; kill -KILL -- -"$pid" 2>/dev/null
      journal "$gate_name" gave-up "Typecheck/tests didn't finish within ${budget}s, so the tree couldn't be checked; not blocking."
      jq -n --arg m "Test gate: typecheck/tests didn't finish within ${budget}s, so they weren't checked (raise TEST_GATE_BUDGET and the hook timeout together)." '{systemMessage: $m}'
      exit 0
    fi
    sleep 1; waited=$((waited + 1))
  done
  wait "$pid"; exit $?
fi
esc=$'\033'   # literal ESC for stripping colour codes (BSD sed has no \x1b)

# No stop_hook_active shortcut: the retry/give-up policy in lib/stop-gate.sh
# decides when to let Claude stop, so an unattended run doesn't quit on the 2nd try.
[[ "${SKIP_TEST_GATE:-}" == "1" ]] && exit 0

proj_dir="${CLAUDE_PROJECT_DIR:-.}"
source "$proj_dir/.claude/hooks/lib/project-roots.sh" 2>/dev/null || FRONTEND_DIR="."
ts_dir="$proj_dir/$FRONTEND_DIR"
cd "$proj_dir" 2>/dev/null || exit 0
[[ -f "$ts_dir/package.json" ]] || exit 0
export FORCE_COLOR=0 NO_COLOR=1 CI=true   # non-interactive: no watch mode, no color codes


base=""
for ref in origin/main origin/master; do
  git rev-parse --verify -q "$ref" >/dev/null 2>&1 && { base="$ref"; break; }
done
[[ -z "$base" && "$mode" == "scoped" ]] && mode="full"   # nothing to scope against

# --- Skip if the tree hasn't changed since the last green gate ---
# Stop fires on every turn, including turns that only talked. Fingerprint = HEAD +
# uncommitted diff + untracked file contents.
state_dir="$proj_dir/.claude/hooks/state"; mkdir -p "$state_dir"
baseline_file="$state_dir/test-gate-baseline.txt"
# The hooks' own state dir is excluded explicitly, so the skip still works if it was
# never gitignored (otherwise writing test-gate-last-green would change the fingerprint).
# Logs that change on every tool call (.claude/audit.log, checkpoints.log) are excluded too,
# or the skip would never hit.
fp_skip=(':(exclude).claude/hooks/state' ':(exclude,glob).claude/*.log')
fingerprint=$( { git rev-parse HEAD; git diff HEAD -- . "${fp_skip[@]}"; \
  git ls-files -z -o --exclude-standard -- . "${fp_skip[@]}" \
    | while IFS= read -r -d '' f; do git hash-object -- "$f"; done; \
  echo "$mode"; } 2>/dev/null | shasum | cut -d' ' -f1 )
green_file="$state_dir/test-gate-last-green"
if [[ "$mode" != "baseline" ]]; then
  [[ -n "$fingerprint" && -f "$green_file" && "$(cat "$green_file")" == "$fingerprint" ]] && exit 0
fi

if [[ "$mode" == "scoped" ]] && git diff --quiet "$base" -- . ':(exclude).claude/hooks/state' 2>/dev/null \
   && [[ -z "$(git ls-files -o --exclude-standard -- . "${fp_skip[@]}")" ]]; then
  gate_passed "$gate_name"   # clear any stale block count (e.g. the change was reverted)
  exit 0   # Nothing differs from the shared branch — nothing to gate.
fi

# From here on the work happens in the frontend project; git and state above used the repo root.
cd "$ts_dir" 2>/dev/null || exit 0
proj_dir="$ts_dir"
pm=$(detect_package_manager "$proj_dir"); [[ "$pm" == "unknown" ]] && pm="npm"
runner=$(detect_task_runner "$proj_dir")

has_script() { jq -e --arg s "$2" '.scripts[$s]' "$1/package.json" >/dev/null 2>&1; }

# Generic fallback for npm / yarn classic / bun workspaces, which have no built-in
# "changed since" filter: changed workspaces, then (repeatedly) anything depending on them.
changed_workspaces_with_dependents() {
  # Plain strings instead of associative arrays: macOS still ships bash 3.2.
  local all files picked="" ws n names added
  all=$(list_workspaces "$proj_dir")
  files=$( { git diff --name-only "$base"; git ls-files -o --exclude-standard; } 2>/dev/null )
  while IFS= read -r ws; do
    [[ -n "$ws" ]] && grep -q "^$ws/" <<< "$files" && picked+="$ws"$'\n'
  done <<< "$all"
  added=1
  while (( added )); do
    added=0
    names=$(while IFS= read -r ws; do [[ -n "$ws" ]] && jq -r .name "$ws/package.json"; done <<< "$picked")
    while IFS= read -r ws; do
      [[ -z "$ws" ]] && continue
      grep -qxF "$ws" <<< "$picked" && continue
      while IFS= read -r n; do
        [[ -z "$n" ]] && continue
        if jq -e --arg n "$n" '[(.dependencies // {}), (.devDependencies // {})] | add | has($n)' \
             "$ws/package.json" >/dev/null 2>&1; then
          picked+="$ws"$'\n'; added=1; break
        fi
      done <<< "$names"
    done <<< "$all"
  done
  echo -n "$picked" | sort -u
}

fail_label=""; fail_out=""
run_step() {  # $1 = label, rest = command. Records the FIRST failure; later steps are skipped.
  local label="$1"; shift
  local out
  [[ -n "$fail_label" ]] && return 0
  if ! out=$("$@" 2>&1); then
    fail_label="$label"
    fail_out=$(echo "$out" | sed -E "s/${esc}\[[0-9;]*m//g" | tail -n 60)
  fi
}
in_dir() { local d="$1"; shift; (cd "$d" && "$@"); }   # no bash -c, so no quoting games

# Per-workspace attribution: which workspace:script pairs are red right now?
# Runs each script directly (no task runner, no cache) — only used by --baseline and
# after a failure, to separate new failures from ones that were already there.
red_pairs() {  # $1 = newline-separated workspaces
  local ws s out
  while IFS= read -r ws; do
    [[ -z "$ws" ]] && continue
    for s in "${scripts[@]}"; do
      has_script "$ws" "$s" || continue
      if ! out=$(cd "$ws" && "$pm" run "$s" 2>&1); then
        echo "$ws:$s"
        echo "$out" | sed -E "s/${esc}\[[0-9;]*m//g" | tail -n 40 > "$state_dir/test-gate-red-$(echo "$ws:$s" | tr -c 'A-Za-z0-9\n' '_').log"
      fi
    done
  done <<< "$1"
}
all_targets() { local w; w=$(list_workspaces "$proj_dir"); [[ -n "$w" ]] && echo "$w" || echo "."; }

scripts=(typecheck test); [[ "$requested" == "full" || "$requested" == "baseline" ]] && scripts+=("test:int")

# ---------- --baseline: record what's already red, then stop ----------
if [[ "$mode" == "baseline" ]]; then
  reds=$(red_pairs "$(all_targets)")
  { echo "# run=${CLAUDE_OVERNIGHT_RUN_ID:-none} head=$(git rev-parse --short HEAD 2>/dev/null) at=$(date -u +%FT%TZ)"
    echo -n "$reds"; [[ -n "$reds" ]] && echo; } > "$baseline_file"
  if [[ -n "$reds" ]]; then
    label="Baseline"; [[ -n "${CLAUDE_OVERNIGHT_REQ:-}" ]] && label="Re-baseline after ${CLAUDE_OVERNIGHT_REQ}"
    journal test-gate note "$label: already red — $(echo "$reds" | paste -sd, -). The gate won't block on these."
    echo "Baseline: pre-existing red: $(echo "$reds" | paste -sd' ' -)"
  else
    echo "Baseline: everything green."
  fi
  exit 0
fi

case "$runner" in
  turbo)
    if [[ "$mode" == "scoped" ]]; then
      run_step "turbo typecheck+test (changed since $base)" pm_exec "$proj_dir" turbo run typecheck test --filter="...[$base]"
    else
      run_step "turbo ${scripts[*]}" pm_exec "$proj_dir" turbo run "${scripts[@]}"
    fi ;;
  nx)
    if [[ "$mode" == "scoped" ]]; then
      run_step "nx affected typecheck+test (base $base)" pm_exec "$proj_dir" nx affected -t typecheck test --base="$base"
    else
      run_step "nx ${scripts[*]}" pm_exec "$proj_dir" nx run-many -t "${scripts[@]}"
    fi ;;
  pnpm)
    for s in "${scripts[@]}"; do
      if [[ "$mode" == "scoped" ]]; then
        run_step "pnpm $s (changed since $base + dependents)" pnpm --filter "...[$base]" --if-present run "$s"
      else
        run_step "pnpm $s (all workspaces)" pnpm -r --if-present run "$s"
      fi
    done ;;
  yarn-berry)
    for s in "${scripts[@]}"; do
      if [[ "$mode" == "scoped" ]]; then
        run_step "yarn $s (changed since $base + dependents)" yarn workspaces foreach --since="$base" -R run "$s"
      else
        run_step "yarn $s (all workspaces)" yarn workspaces foreach --all run "$s"
      fi
    done ;;
  yarn-classic|bun|npm)
    if [[ "$mode" == "scoped" ]]; then targets=$(changed_workspaces_with_dependents)
    else targets=$(list_workspaces "$proj_dir"); fi
    while IFS= read -r ws; do
      [[ -z "$ws" ]] && continue
      for s in "${scripts[@]}"; do
        has_script "$ws" "$s" && run_step "$ws: $s" in_dir "$ws" "$pm" run "$s"
      done
    done <<< "$targets" ;;
  single)
    for s in "${scripts[@]}"; do
      has_script . "$s" && run_step "$s" "$pm" run "$s"
    done ;;
esac

# ---------- decide ----------
if [[ -z "$fail_label" ]]; then
  gate_passed "$gate_name"
  echo "$fingerprint" > "$green_file"
  exit 0
fi

summary="$fail_label"; details="$fail_out"
# A baseline from THIS overnight run lets us ignore failures that were already there.
if [[ -f "$baseline_file" ]] && is_overnight \
   && head -n1 "$baseline_file" | grep -qF "run=${CLAUDE_OVERNIGHT_RUN_ID:-}"; then
  if [[ "$mode" == "scoped" && "$runner" != "single" ]]; then targets=$(changed_workspaces_with_dependents); else targets=$(all_targets); fi
  [[ -z "$targets" ]] && targets=$(all_targets)
  reds=$(red_pairs "$targets")
  new_reds=$(comm -13 <(tail -n +2 "$baseline_file" | sort -u) <(echo "$reds" | grep . | sort -u) | grep . || true)
  if [[ -z "$new_reds" ]]; then
    journal "$gate_name" note "Only pre-existing failures remain ($(echo "$reds" | paste -sd, -)); not blocking."
    gate_passed "$gate_name"
    echo "$fingerprint" > "$green_file"
    exit 0
  fi
  summary="new failures: $(echo "$new_reds" | paste -sd, -)"
  first=$(echo "$new_reds" | head -n1 | tr -c 'A-Za-z0-9\n' '_')
  details=$(cat "$state_dir/test-gate-red-$first.log" 2>/dev/null || echo "$fail_out")
fi

if gate_should_block "$gate_name" "$summary"; then
  {
    echo "Test gate failed — $summary"
    gate_block_hint
    echo "Tail of output:"
    echo "$details"
  } >&2
  exit 2
fi
exit 0   # gave up — journaled for the morning report
