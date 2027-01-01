#!/usr/bin/env bash
# .claude/hooks/lib/stop-gate.sh — source this; don't run it. Requires run-journal.sh.
# Shared retry policy for Stop-event gates, built for unattended runs:
#   - keep blocking while Claude is making progress (the tree changes between attempts);
#   - give up — let Claude stop, and journal it at the top of the morning report — after
#     GATE_MAX_BLOCKS blocks, or as soon as an attempt made no change at all.
# Deliberately does NOT use stop_hook_active (which would allow a stop on the 2nd try).

# HEAD + uncommitted diff + untracked file contents: "has anything changed?"
# Whole repo from the project root (not just the cwd's subtree), NUL-safe file names, and
# never the hooks' own output (state/, and logs like .claude/audit.log and checkpoints.log):
# they grow on every block or tool call, so counting them would make every attempt look like
# progress and the no-progress give-up would never fire.
tree_fingerprint() {
  local root="${CLAUDE_PROJECT_DIR:-.}" skip=':(exclude).claude/hooks/state' logs=':(exclude,glob).claude/*.log'
  { git -C "$root" rev-parse HEAD; git -C "$root" diff HEAD -- . "$skip" "$logs"; \
    git -C "$root" ls-files -z -o --exclude-standard -- . "$skip" "$logs" \
      | while IFS= read -r -d '' f; do git -C "$root" hash-object -- "$f"; done; } \
    2>/dev/null | shasum | cut -d' ' -f1
}

gate_state_file() {
  local dir="${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/state/gates"
  mkdir -p "$dir"
  find "$dir" -name '*.state' -mtime +7 -delete 2>/dev/null   # old sessions' counters
  echo "$dir/$1-${JOURNAL_SESSION:-nosession}.state"
}

# gate_should_block <gate> <one-line summary>
#   returns 0 -> caller should block (exit 2); returns 1 -> give up (exit 0)
gate_should_block() {
  local gate="$1" summary="$2" file fp
  local blocks=0 noprog=0 last="" gave_up=0 sum=""
  file=$(gate_state_file "$gate")
  # shellcheck disable=SC1090
  [[ -f "$file" ]] && source "$file"
  fp=$(tree_fingerprint)
  if (( gave_up )); then
    # Already gave up on this failure — stay out of the way. But if the tree has since changed
    # AND the failure is a different one, that's a new problem: start a fresh retry budget
    # rather than letting it through silently for the rest of the session.
    [[ "$fp" == "$last" || "$summary" == "$sum" ]] && return 1
    blocks=0; noprog=0; last=""; gave_up=0
  fi
  if [[ -n "$last" && "$fp" == "$last" ]]; then noprog=$((noprog + 1)); else noprog=0; fi
  blocks=$((blocks + 1))
  if (( blocks > ${GATE_MAX_BLOCKS:-3} || noprog >= ${GATE_MAX_NO_PROGRESS:-1} )); then
    printf 'blocks=%d\nnoprog=%d\nlast=%q\ngave_up=1\nsum=%q\n' "$blocks" "$noprog" "$fp" "$summary" > "$file"
    local why="no change since the last attempt"; (( noprog == 0 )) && why="$((blocks - 1)) attempts"
    journal "$gate" gave-up "Gave up after $why: $summary"
    return 1
  fi
  printf 'blocks=%d\nnoprog=%d\nlast=%q\ngave_up=0\nsum=%q\n' "$blocks" "$noprog" "$fp" "$summary" > "$file"
  journal "$gate" gate-blocked "Attempt $blocks: $summary"
  return 0
}

# gate_passed <gate> — clears state; journals a recovery if it had been blocking.
gate_passed() {
  local file blocks=0 gave_up=0 noprog=0 last="" sum=""
  file=$(gate_state_file "$1")
  if [[ -f "$file" ]]; then
    # shellcheck disable=SC1090
    source "$file"
    (( blocks > 0 && ! gave_up )) && journal "$1" note "Green after $blocks blocked attempt(s)."
    rm -f "$file"
  fi
}

# Message suffix Claude sees on a block, so it fixes forward instead of waiting.
gate_block_hint() {
  echo "Fix it and try to finish again. If it can't be fixed in this session, record why with: bash .claude/hooks/journal-cli.sh needs-you \"<what's wrong and what you tried>\" — the gate gives up on its own after ${GATE_MAX_BLOCKS:-3} attempts or an attempt with no changes, and the failure goes to the morning report."
}
