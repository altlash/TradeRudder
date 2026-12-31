#!/usr/bin/env bash
# .claude/hooks/auto-commit-checkpoint.sh
set -uo pipefail

cat > /dev/null   # stdin isn't needed; read it so Claude Code's pipe doesn't block
proj_dir="${CLAUDE_PROJECT_DIR:-.}"

# Not a git repo at all — nothing to checkpoint.
git -C "$proj_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0

# --show-current prints nothing (and still exits 0) on a detached HEAD.
branch="$(git -C "$proj_dir" branch --show-current 2>/dev/null)"
branch="${branch:-detached}"

# Snapshots the current index+worktree as a commit object without touching
# the working tree, the index, or the visible stash list. Prints nothing
# (empty stdout) if the tree is clean — nothing to checkpoint that turn.
hash="$(git -C "$proj_dir" stash create 2>/dev/null || true)"
[[ -z "$hash" ]] && exit 0

timestamp="$(date -u +"%Y%m%dT%H%M%SZ")"
# The hash suffix keeps two checkpoints taken in the same second (a blocked Stop re-fires
# quickly) from overwriting each other's ref and losing the first snapshot.
ref="refs/claude-checkpoints/${branch}/${timestamp}-${hash:0:12}"

# Deliberately update-ref, not `git stash store` — see Setup above on why
# this namespace stays separate from the maintainer's own stash usage.
git -C "$proj_dir" update-ref "$ref" "$hash" 2>/dev/null || exit 0   # no ref, no log line

log_file="${proj_dir}/.claude/checkpoints.log"
mkdir -p "$(dirname "$log_file")"
echo "${timestamp}  ${hash}  ${branch}  ${ref}" >> "$log_file"

exit 0
