#!/usr/bin/env bash
# .claude/hooks/test-gate-java.sh [--baseline]   (renamed from test-gate.sh; builds in backend/)
# Stop / SubagentStop: block finishing while the Maven/Gradle suite (JUnit + Cucumber)
# has NEW failing tests. --baseline (run by the overnight launcher, not as a hook)
# records the tests that were already failing, per test case, from the JUnit XML reports.
set -uo pipefail

proj_dir="${CLAUDE_PROJECT_DIR:-$PWD}"; proj_dir="${proj_dir%/}"
lib="$proj_dir/.claude/hooks/lib"
# A gate whose libraries are missing must not pass silently: say so (non-blocking error, shown
# to the user). Without this, the missing gate_should_block "returned" 127 = give up = exit 0.
for f in detect-build-tool.sh run-journal.sh stop-gate.sh junit-failures.py; do
  [[ -f "$lib/$f" ]] || { echo "test-gate: $lib/$f is missing — the test gate is NOT running." >&2; exit 1; }
done
command -v python3 >/dev/null 2>&1 || { echo "test-gate: python3 not found — the test gate is NOT running." >&2; exit 1; }
# shellcheck source=/dev/null
source "$lib/detect-build-tool.sh"
# shellcheck source=/dev/null
source "$lib/run-journal.sh"
# shellcheck source=/dev/null
source "$lib/stop-gate.sh"

mode="gate"; [[ "${1:-}" == "--baseline" ]] && mode="baseline"
input=""; [[ "$mode" == "gate" ]] && input=$(cat)
journal_init "$input"
[[ "${SKIP_TEST_GATE:-}" == "1" ]] && exit 0
# No stop_hook_active shortcut — lib/stop-gate.sh decides when to give up.

cd "$proj_dir" 2>/dev/null || exit 0
backend_root="$(java_root)"
[[ -d "$backend_root" ]] || exit 0
state_dir="$proj_dir/.claude/hooks/state"; mkdir -p "$state_dir"
baseline_file="$state_dir/test-gate-baseline-java.txt"
green_file="$state_dir/test-gate-green-java.fp"
budget="${TEST_GATE_BUDGET:-540}"   # seconds; keep below the hook's timeout (600)

case "$(detect_build_tool "$backend_root")" in
  gradle) test_cmd=("$(gradle_cmd)" test --continue) ;;   # --continue: run every module's tests, not stop at the first red one
  maven)  test_cmd=("$(mvn_cmd)" -B -fae test) ;;         # -fae: fail at end, so every module's tests still run
  *)      exit 0 ;;
esac

# Nothing changed since the last green run (e.g. a turn that only answered a question):
# don't re-run a multi-minute suite to learn the same thing.
fp=$(tree_fingerprint)
if [[ "$mode" == "gate" && -f "$green_file" && "$(cat "$green_file")" == "$fp" ]]; then
  gate_passed test-gate-java
  exit 0
fi

# Run the suite under a time budget (portable; macOS has no coreutils `timeout`), then
# collect failing test cases from reports written by THIS run.
marker=$(mktemp); out=$(mktemp); trap 'rm -f "$marker" "$out"' EXIT
sleep 1   # reports must be strictly newer than the marker on 1-second-resolution filesystems
( cd "$backend_root" && "${test_cmd[@]}" ) > "$out" 2>&1 &
pid=$!; waited=0
while kill -0 "$pid" 2>/dev/null; do
  if (( waited >= budget )); then
    kill "$pid" 2>/dev/null; sleep 2; kill -9 "$pid" 2>/dev/null
    journal test-gate gave-up "Test suite didn't finish within ${budget}s, so it couldn't be checked; not blocking."
    jq -n --arg m "Test gate: the suite didn't finish within ${budget}s, so it wasn't checked (raise TEST_GATE_BUDGET and the hook timeout together)." '{systemMessage: $m}'
    exit 0
  fi
  sleep 1; waited=$((waited + 1))
done
wait "$pid"; code=$?
output=$(cat "$out")
failing=$(python3 "$lib/junit-failures.py" "$proj_dir" "$marker" | sort -u)
build_broken=false
[[ $code -ne 0 && -z "$failing" ]] && build_broken=true   # red, but no test results: compile/setup failure
# With --continue / -fae, a module that doesn't compile sits next to modules whose tests ran.
# Don't let their (possibly baselined) failures hide it.
if [[ $code -ne 0 ]] && grep -qE "COMPILATION ERROR|Compilation failure|Compilation failed|Execution failed for task '[^']*:compile[A-Za-z]*'" <<< "$output"; then
  build_broken=true
fi

if [[ "$mode" == "baseline" ]]; then
  { echo "# run=${CLAUDE_OVERNIGHT_RUN_ID:-none} head=$(git rev-parse --short HEAD 2>/dev/null) build_broken=$build_broken"
    [[ -n "$failing" ]] && echo "$failing"; } > "$baseline_file"
  if [[ "$build_broken" == true ]]; then
    journal test-gate warning "Baseline: the build itself is broken before the run started (it doesn't compile, or produced no test results). The gate will block on any failure tonight."
  elif [[ -n "$failing" ]]; then
    label="Baseline"; [[ -n "${CLAUDE_OVERNIGHT_REQ:-}" ]] && label="Re-baseline after ${CLAUDE_OVERNIGHT_REQ}"
    journal test-gate note "$label: $(echo "$failing" | wc -l | tr -d ' ') test(s) already failing ($(echo "$failing" | head -n 5 | paste -sd, -)); the gate won't block on these."
  fi
  echo "Baseline recorded: $(echo "$failing" | grep -c . || true) failing test(s), build_broken=$build_broken"
  exit 0
fi

if [[ $code -eq 0 ]]; then
  echo "$fp" > "$green_file"
  gate_passed test-gate-java
  exit 0
fi
rm -f "$green_file"

summary="test suite red"; new="$failing"
if [[ "$build_broken" == true ]]; then
  summary="build/compile failure"
  [[ -n "$failing" ]] && summary="$summary (plus $(echo "$failing" | wc -l | tr -d ' ') failing test(s))"
elif [[ -f "$baseline_file" ]] && is_overnight \
     && head -n1 "$baseline_file" | grep -qF "run=${CLAUDE_OVERNIGHT_RUN_ID:-} " \
     && head -n1 "$baseline_file" | grep -qF "build_broken=false"; then
  new=$(comm -13 <(tail -n +2 "$baseline_file" | sort -u) <(echo "$failing") | grep . || true)
  if [[ -z "$new" ]]; then
    journal test-gate note "Only pre-existing test failures remain ($(echo "$failing" | wc -l | tr -d ' ')); not blocking."
    exit 0
  fi
  summary="$(echo "$new" | wc -l | tr -d ' ') new failing test(s): $(echo "$new" | head -n 5 | paste -sd, -)"
else
  summary="$(echo "$failing" | wc -l | tr -d ' ') failing test(s): $(echo "$failing" | head -n 5 | paste -sd, -)"
fi

if gate_should_block test-gate-java "$summary"; then
  {
    echo "Test gate failed — $summary"
    [[ -n "$new" ]] && { echo "Failing tests:"; echo "$new" | head -n 20; }
    gate_block_hint
    echo "Tail of output:"
    echo "$output" | tail -n 60
  } >&2
  exit 2
fi
exit 0   # gave up — journaled for the morning report
