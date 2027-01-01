#!/usr/bin/env bash
# .claude/hooks/journal-cli.sh <kind> "<message>"
# The one sanctioned way for Claude to leave something for the maintainer during an unattended
# run, instead of asking. kinds: needs-you | skipped | done | note
set -uo pipefail
# Find the library next to this script, not via the cwd: Claude may have cd'd into a subfolder.
hooks_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export CLAUDE_PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$(cd "$hooks_dir/../.." && pwd)}"
source "$hooks_dir/lib/run-journal.sh" || { echo "journal-cli.sh: lib/run-journal.sh not found; nothing recorded" >&2; exit 1; }

kind="${1:-}"; shift || true
msg="$*"
case "$kind" in
  needs-you|skipped|done|note) ;;
  *) echo "usage: journal-cli.sh needs-you|skipped|done|note \"message\"" >&2; exit 1 ;;
esac
[[ -z "$msg" ]] && { echo "journal-cli.sh: message is required" >&2; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "journal-cli.sh: jq is missing; nothing recorded" >&2; exit 1; }
journal claude "$kind" "$msg"
echo "Recorded for the morning report ($kind)."
