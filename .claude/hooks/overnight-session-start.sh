#!/usr/bin/env bash
# .claude/hooks/overnight-session-start.sh
# SessionStart: when the overnight launcher started this session (CLAUDE_OVERNIGHT=1),
# tell Claude the rules of an unattended run before its first turn. Silent otherwise.
set -uo pipefail
[[ "${CLAUDE_OVERNIGHT:-}" == "1" ]] || exit 0

title="${CLAUDE_OVERNIGHT_REQ_TITLE:-the queued requirement}"
branch="${CLAUDE_OVERNIGHT_BRANCH:-$(git -C "${CLAUDE_PROJECT_DIR:-.}" branch --show-current 2>/dev/null)}"

cat <<RULES
UNATTENDED OVERNIGHT RUN. Nobody is watching; the maintainer reads a report in the morning.
- Requirement: "$title" (full text is in your prompt). Do only this requirement.
- Never ask a question or wait for input. Make the most reasonable call and record the assumption:
    bash .claude/hooks/journal-cli.sh note "<assumption you made>"
- Anything only the maintainer can do or decide (credentials, product calls, breaking API changes, on-device checks):
    bash .claude/hooks/journal-cli.sh needs-you "<what and why>"   — then keep going with the rest.
- If you leave part of the requirement undone: bash .claude/hooks/journal-cli.sh skipped "<what and why>"
- When a hook blocks something, don't retry it or work around it. It's already recorded; move on.
- Work on branch $branch. Commit as you complete pieces: git commit -m "overnight: $title — <piece>".
- Don't edit anything under .claude/ (hooks, settings, the queue); those are off-limits tonight.
- End with a short plain summary of what you did and what's left. It goes straight into the report.
RULES
exit 0
