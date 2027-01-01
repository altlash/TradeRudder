#!/usr/bin/env bash
# .claude/hooks/secret-guard-context-entry.sh
# PreToolUse (Read|Grep|Bash|mcp__.*): keep a real secret from entering Claude's context.
# Fails CLOSED: a crash or any exit other than 2 would let the tool call through.
set -uo pipefail

journal() { :; }; journal_init() { :; }; NO_WAIT=""   # no-ops unless the run journal is installed
lib="${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib"
[[ -f "$lib/run-journal.sh" ]] && source "$lib/run-journal.sh"
fail_closed() {
  echo "Blocked: the secret guard couldn't check this tool call ($1), so it wasn't run. $NO_WAIT" >&2
  exit 2
}
# shellcheck source=/dev/null
{ source "$lib/secret-patterns.sh" && declare -F scan_for_secrets >/dev/null; } 2>/dev/null \
  || fail_closed "lib/secret-patterns.sh is missing"
command -v jq >/dev/null 2>&1 || fail_closed "jq is not installed"

input="$(cat)"
tool_name="$(jq -r '.tool_name // empty' <<< "$input" 2>/dev/null)" || fail_closed "unreadable hook input"
cwd="$(jq -r '.cwd // empty' <<< "$input")"
journal_init "$input"

deny() {
  # Journal the pattern LABEL and the tool — never the matched text.
  journal secret-guard blocked "Kept a $1 out of Claude's context ($tool_name)."
  echo "Blocked: this would put a $1 into Claude's context. See Secret & PII Exposure Guard Hook. If the task needs this value, record it with: bash .claude/hooks/journal-cli.sh needs-you \"<which credential and why>\" and continue without it." >&2
  exit 2
}

MAX_SCAN_BYTES=2000000   # files bigger than this are scanned up to here, not skipped
scan_file_if_safe() {
  local target="$1"
  # shellcheck disable=SC2088  # a literal "~/" from the tool input, expanded here
  [[ "$target" == "~/"* ]] && target="$HOME/${target#\~/}"
  [[ "$target" != /* && -n "$cwd" ]] && target="$cwd/$target"
  [[ -f "$target" && -r "$target" ]] || return 0          # follows symlinks
  # Binary = a NUL byte in the first 8 KB. (Not `file`: it describes PEM/OpenSSH keys as
  # "private key", not "text", and it isn't installed on every Linux image.)
  [[ $(head -c 8192 "$target" | LC_ALL=C tr -d -c '\000' | wc -c) -gt 0 ]] && return 0
  scan_for_secrets "$(head -c "$MAX_SCAN_BYTES" "$target")" | head -n1
}

# Shell commands that print a file's contents. For these, the files named on the
# command line are scanned too (cat .env, tail -n1 id_rsa, jq . secrets.json).
READERS=" cat head tail less more bat nl tac strings xxd od hexdump base64 jq yq grep egrep fgrep rg ag awk sed sort uniq cut column diff cmp "
scan_command_files() {
  local part tok first hit
  # One part per line (split on ; & | ( ) and newlines); words split with xargs,
  # which honours quotes, so "my secrets.yml" stays one word.
  while IFS= read -r part; do
    first=""
    while IFS= read -r tok; do
      if [[ -z "$first" ]]; then
        case "$tok" in *=*|sudo|command|env|nice|time) continue ;; esac   # VAR=x cat …, sudo cat …
        first="${tok##*/}"
        [[ "$READERS" == *" $first "* ]] || break
        continue
      fi
      [[ "$tok" == -* ]] && continue
      tok="${tok#<}"
      hit="$(scan_file_if_safe "$tok")"
      [[ -n "$hit" ]] && { echo "$hit (in '$tok', which this command prints)"; return; }
    done < <(printf '%s\n' "$part" | xargs -n1 printf '%s\n' 2>/dev/null)
  done < <(printf '%s\n' "$1" | tr ';&|()' '\n\n\n\n\n')
}

match=""
case "$tool_name" in
  Read)
    file_path="$(jq -r '.tool_input.file_path // empty' <<< "$input")"
    match="$(scan_file_if_safe "$file_path")"
    ;;
  Grep)
    # Only pre-scannable when the target is a single file — see Notes on
    # why a directory-scoped Grep isn't covered here.
    target="$(jq -r '.tool_input.path // empty' <<< "$input")"
    match="$(scan_file_if_safe "$target")"
    ;;
  Bash)
    command="$(jq -r '.tool_input.command // empty' <<< "$input")"
    match="$(scan_for_secrets "$command" | head -n1)"
    if [[ -n "$match" ]]; then
      match="$match (embedded directly in the command text)"
    else
      match="$(scan_command_files "$command")"
    fi
    ;;
  *)
    # Anything matching mcp__.* — scan the tool call's own arguments.
    # Can't see what an external MCP server will *return*, only what
    # Claude is about to send it.
    tool_input="$(jq -c '.tool_input // {}' <<< "$input")"
    match="$(scan_for_secrets "$tool_input" | head -n1)"
    [[ -n "$match" ]] && match="$match (embedded directly in the tool call arguments)"
    ;;
esac

[[ -n "$match" ]] && deny "$match"
exit 0
