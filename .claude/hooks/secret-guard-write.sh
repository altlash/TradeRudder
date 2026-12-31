#!/usr/bin/env bash
# .claude/hooks/secret-guard-write.sh
# PreToolUse (Edit|MultiEdit|Write|NotebookEdit): keep Claude from hardcoding a secret.
# Fails CLOSED: a crash or any exit other than 2 would let the write through.
set -uo pipefail

journal() { :; }; journal_init() { :; }; NO_WAIT=""   # no-ops unless the run journal is installed
lib="${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib"
[[ -f "$lib/run-journal.sh" ]] && source "$lib/run-journal.sh"
fail_closed() {
  echo "Blocked: the secret guard couldn't check this edit ($1), so it wasn't made. $NO_WAIT" >&2
  exit 2
}
# shellcheck source=/dev/null
{ source "$lib/secret-patterns.sh" && declare -F scan_for_secrets >/dev/null; } 2>/dev/null \
  || fail_closed "lib/secret-patterns.sh is missing"
command -v jq >/dev/null 2>&1 || fail_closed "jq is not installed"

input="$(cat)"
tool_name="$(jq -r '.tool_name // empty' <<< "$input" 2>/dev/null)" || fail_closed "unreadable hook input"
journal_init "$input"

new_text=""
case "$tool_name" in
  Write)        new_text="$(jq -r '.tool_input.content // empty' <<< "$input")" ;;
  Edit)         new_text="$(jq -r '.tool_input.new_string // empty' <<< "$input")" ;;
  MultiEdit)    new_text="$(jq -r '[.tool_input.edits[]?.new_string // empty] | join("\n")' <<< "$input")" ;;
  NotebookEdit) new_text="$(jq -r '.tool_input.new_source // empty' <<< "$input")" ;;
esac

[[ -z "$new_text" ]] && exit 0

match="$(scan_for_secrets "$new_text" | head -n1)"
if [[ -n "$match" ]]; then
  target="$(jq -r '.tool_input.file_path // .tool_input.notebook_path // "a file"' <<< "$input")"
  journal secret-guard blocked "Stopped a $match from being hardcoded into $target."
  echo "Blocked: this write would hardcode a $match. Use an environment variable or a secrets-manager reference instead. If it's deliberate test data, use an obviously fake value (e.g. 'changeme-…'), or record it with: bash .claude/hooks/journal-cli.sh needs-you \"<why>\". See Secret & PII Exposure Guard Hook." >&2
  exit 2
fi

exit 0
