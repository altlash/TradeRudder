#!/usr/bin/env bash
# .claude/hooks/lib/run-journal.sh — source this; don't run it.
# One JSONL journal per overnight run (or per day when interactive). Every hook that
# blocks, gives up, allows something risky, or needs the maintainer writes one line here, so
# the morning report never depends on Claude remembering to mention it.
#
#   journal_init "$input"            # once per hook run: captures session_id
#   journal <hook> <kind> <message>  # kinds: blocked | allowed-risky | warning |
#                                    #   gate-blocked | gave-up | needs-you | stuck | note | done | skipped

JOURNAL_SESSION="${JOURNAL_SESSION:-}"

is_overnight() { [[ "${CLAUDE_OVERNIGHT:-}" == "1" ]]; }

journal_file() {
  local dir="${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/state/journal"
  mkdir -p "$dir" 2>/dev/null
  find "$dir" -name 'interactive-*.jsonl' -mtime +30 -delete 2>/dev/null   # keep daytime journals a month
  echo "$dir/${CLAUDE_OVERNIGHT_RUN_ID:-interactive-$(date +%Y-%m-%d)}.jsonl"
}

journal_init() {
  JOURNAL_SESSION=$(printf '%s' "${1:-}" | jq -r '.session_id // empty' 2>/dev/null)
}

journal() {
  local hook="$1" kind="$2" msg="$3"
  jq -nc --arg ts "$(date -u +%Y-%m-%dT%H:%M:%SZ)" --arg run "${CLAUDE_OVERNIGHT_RUN_ID:-}" \
         --arg session "$JOURNAL_SESSION" --arg req "${CLAUDE_OVERNIGHT_REQ:-}" \
         --arg hook "$hook" --arg kind "$kind" --arg msg "$msg" \
    '{ts:$ts, run:$run, session:$session, requirement:$req, hook:$hook, kind:$kind, message:$msg}' \
    >> "$(journal_file)" 2>/dev/null || true
}

# Standard closing line for a blocked action, so Claude never waits on a human.
# shellcheck disable=SC2034  # used by the hooks that source this file
NO_WAIT="This is recorded for the maintainer's morning report. Don't retry it or look for a workaround; continue with the rest of the task."
