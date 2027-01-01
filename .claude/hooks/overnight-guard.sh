#!/usr/bin/env bash
# .claude/hooks/overnight-guard.sh
# PreToolUse (Edit|MultiEdit|Write|NotebookEdit|Bash), overnight only: keep an unattended
# Claude from switching off its own guardrails or rewriting the evidence — hook scripts,
# settings, the run journal, the requirement queue — and from leaving the night's branch.
# Fails CLOSED: overnight, anything it can't evaluate (no jq) is denied, not waved through.
set -uo pipefail
[[ "${CLAUDE_OVERNIGHT:-}" == "1" ]] || exit 0

proj_dir="${CLAUDE_PROJECT_DIR:-.}"
journal() { :; }; journal_init() { :; }; NO_WAIT=""   # fallbacks if the library is missing
[[ -f "$proj_dir/.claude/hooks/lib/run-journal.sh" ]] && source "$proj_dir/.claude/hooks/lib/run-journal.sh"
input="$(cat)"

deny() {
  journal overnight-guard blocked "$1"
  echo "Blocked (overnight run): $1 $NO_WAIT" >&2
  exit 2
}

command -v jq >/dev/null 2>&1 || deny "jq is missing, so the overnight guard can't check this call."
journal_init "$input"
tool="$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null)"
cwd="$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)"

# Edit/Write: the three protected areas. Case-insensitive (macOS file systems are).
PROTECTED_RE='(^|[^A-Za-z0-9_.-])\.claude/(settings(\.local)?\.json$|hooks(/|$)|overnight(/|$))'
# Bash: any mention of .claude as a path component (rm -rf .claude, cd .claude && …,
# .claude//settings.json all count). Reading is still fine; only writes are denied.
PROTECTED_BASH_RE='(^|[^A-Za-z0-9_-])\.claude([^A-Za-z0-9_-]|$)'
GIT='\bgit([[:space:]]+-[Cc][[:space:]]+[^[:space:]]+)*[[:space:]]+'   # also matches git -C dir …
# Shell operations that change files.
WRITE_RE=">|\\btee\\b|\\bsed[[:space:]]+(-[a-zA-Z]*i|--in-place)|\\bperl[[:space:]]+-[a-zA-Z]*i|\\b(rm|rmdir|unlink|mv|cp|chmod|chown|ln|truncate|touch|install|rsync|dd|patch)\\b|${GIT}(checkout|restore|rm|mv|clean|stash|apply)\\b|\\b(python3?|node|ruby)[[:space:]]+-(c|e)\\b"

case "$tool" in
  Edit|MultiEdit|Write|NotebookEdit)
    file_path="$(printf '%s' "$input" | jq -r '.tool_input.file_path // .tool_input.notebook_path // empty')"
    rel="${file_path#"$proj_dir"/}"
    rel="$(printf '/%s' "$rel" | sed -e 's#//*#/#g' -e 's#/\./#/#g')"   # .claude//x, .claude/./x
    grep -qiE "$PROTECTED_RE" <<< "$rel" \
      && deny "'${rel#/}' is part of the overnight machinery (hooks, settings, journal or queue)."
    ;;
  Bash)
    command="$(printf '%s' "$input" | jq -r '.tool_input.command // empty')"
    # Running one hook script (e.g. journal-cli.sh) with literal arguments is fine: single-quoted,
    # or double-quoted without $ or backticks (so no "$(…)" smuggled into the message), one line only.
    single_hook_call='^[[:space:]]*(bash[[:space:]]+|sh[[:space:]]+)?("?\$CLAUDE_PROJECT_DIR"?/)?\.claude/hooks/[A-Za-z0-9_./-]+\.sh([[:space:]]+('"'"'[^'"'"']*'"'"'|"[^"$`\\]*"|[^;&|<>`$"'"'"'\\[:space:]]+))*[[:space:]]*$'
    touches_protected=0
    grep -qiE "$PROTECTED_BASH_RE" <<< "$command" && touches_protected=1
    case "$cwd" in "$proj_dir"/.claude|"$proj_dir"/.claude/*) touches_protected=1 ;; esac   # after a cd .claude
    if (( touches_protected )) && grep -qE "$WRITE_RE" <<< "$command"; then
      if [[ "$command" == *$'\n'* ]] || ! grep -qE "$single_hook_call" <<< "$command"; then
        deny "the command changes files under .claude/ (hooks, settings, journal or queue)."
      fi
    fi
    # Stay on tonight's branch; don't rewrite history.
    if grep -qE "${GIT}(switch|checkout)\\b[^;&|]*([[:space:]]-[bBcC]\\b|[[:space:]](main|master|origin/[^[:space:]]*|release/[^[:space:]]*)([[:space:]]|\$))" <<< "$command" \
       || grep -qE "${GIT}(rebase|branch[[:space:]]+-[dD]|push[[:space:]].*--delete|reflog[[:space:]]+expire|filter-branch)\\b" <<< "$command"; then
      deny "switching or creating branches (tonight's work stays on ${CLAUDE_OVERNIGHT_BRANCH:-the overnight branch}) and rewriting history are off during an overnight run."
    fi
    ;;
esac
exit 0
