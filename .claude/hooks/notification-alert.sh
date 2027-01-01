#!/usr/bin/env bash
# .claude/hooks/notification-alert.sh
set -uo pipefail

input="$(cat)"
message="$(printf '%s' "$input" | jq -r '.message // empty' 2>/dev/null)"
message="${message:-Claude Code needs your attention.}"
ntype="$(printf '%s' "$input" | jq -r '.notification_type // empty' 2>/dev/null)"
cwd="$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)"
project_name="$(basename "${cwd:-unknown}")"

# --- Unattended overnight run: nobody is there to answer, so a notification means the
# run is stuck (waiting on a permission prompt or on input). Journal it for the morning
# report instead of alerting a sleeping person.
if [[ "${CLAUDE_OVERNIGHT:-}" == "1" ]]; then
  export CLAUDE_PROJECT_DIR="${CLAUDE_PROJECT_DIR:-${cwd:-.}}"
  if [[ -f "$CLAUDE_PROJECT_DIR/.claude/hooks/lib/run-journal.sh" ]]; then
    source "${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib/run-journal.sh"
    journal_init "$input"
    journal notification stuck "Claude Code waited on a human${ntype:+ ($ntype)}: $message"
  fi
  exit 0
fi

# --- Desktop notification (macOS) ---
# Text goes in as arguments, never spliced into the AppleScript source: a quote in the message
# would otherwise break the script, and a crafted one could run AppleScript (do shell script …).
if command -v osascript >/dev/null 2>&1; then
  osascript -e 'on run argv' -e 'display notification (item 1 of argv) with title (item 2 of argv)' -e 'end run' \
    "$message" "Claude Code — $project_name" >/dev/null 2>&1 || true
fi

# --- Optional Slack alert, only if a webhook URL is configured ---
if [[ -n "${CLAUDE_NOTIFICATION_SLACK_WEBHOOK:-}" ]]; then
  jq -n --arg text "*Claude Code — ${project_name}*: ${message}" '{text: $text}' \
    | curl -fsS -X POST -H 'Content-Type: application/json' -d @- \
        "${CLAUDE_NOTIFICATION_SLACK_WEBHOOK}" >/dev/null 2>&1 || true
fi

exit 0
