#!/usr/bin/env bash
# .claude/hooks/audit-log.sh
set -uo pipefail
# Best-effort: a missing jq or an odd payload must not turn every tool call into a hook error.
command -v jq >/dev/null 2>&1 || exit 0

input=$(cat)
printf '%s' "$input" | jq -e 'type == "object"' >/dev/null 2>&1 || exit 0

tool_name=$(printf '%s' "$input" | jq -r '.tool_name // "unknown"')
tool_input=$(printf '%s' "$input" | jq -c '.tool_input // {}')
tool_use_id=$(printf '%s' "$input" | jq -r '.tool_use_id // ""')
session_id=$(printf '%s' "$input" | jq -r '.session_id // "unknown"')
timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

log_file="${CLAUDE_AUDIT_LOG_DIR:-$HOME/.claude/audit-logs}/$(basename "${CLAUDE_PROJECT_DIR:-$PWD}").log"   # adapted: outside the repo
mkdir -p "$(dirname "$log_file")"

# Build the log line with jq rather than string concatenation, so a
# command containing quotes or newlines (tool_input.command for Bash,
# especially) can't produce broken JSON.
line=$(jq -n -c \
  --arg ts "$timestamp" \
  --arg session "$session_id" \
  --arg tool "$tool_name" \
  --arg id "$tool_use_id" \
  --argjson input "$tool_input" \
  '{timestamp: $ts, session_id: $session, tool_use_id: $id, tool_name: $tool, tool_input: $input}') || exit 0

# Parallel tool calls run this hook in parallel, and a long line (a Write's whole content) can
# be written in several chunks, so take a short mkdir lock (portable; macOS has no flock).
# After ~2s it writes anyway rather than lose the line to a stale lock.
lock="$log_file.lock"
for _ in $(seq 1 40); do mkdir "$lock" 2>/dev/null && break; sleep 0.05; done
printf '%s\n' "$line" >> "$log_file" 2>/dev/null
rmdir "$lock" 2>/dev/null
exit 0
