# Worktree and run record

Commands are examples; use the repository's own conventions. Everything here is local. Nothing is pushed.

## Create the worktree
```
git status --porcelain                         # tracked files must be clean
git rev-parse --abbrev-ref HEAD                # note the starting branch (never main/master/develop/release)
git check-ignore -q .worktrees/ && echo ignored # decide where the worktree goes (keep the trailing slash)
git worktree add .worktrees/<slug> -b plan/<slug>        # if .worktrees is ignored
git worktree add ../<repo>-<slug>-wt -b plan/<slug>      # otherwise, sibling folder
```
- If the branch `plan/<slug>` already exists, find its worktree with `git worktree list` and **resume** there.
- If the starting branch is itself a protected or shared branch, that is fine for the *base*; the work happens on the new branch.
- Never edit `.gitignore`. Suggest: `.worktrees/` and `docs/plans/*.run/` if the user wants them hidden. A `.claude/` folder in the worktree (installed skills) may also show as untracked; leave it alone.
- The worktree branches from the current HEAD. The plan's "Written against" commit must be an ancestor of it; if not, say how they differ before starting.
- If the user limited you to one folder, create `.worktrees/<slug>` inside it even if it is not git-ignored, and say so.
- After creating it, run the project's standard build or test command once in the worktree to confirm the baseline (record the result in `task_plan.md`; zero tests found is "no tests yet", not green). A red baseline is a finding for the user, not something to fix inside this plan.

## Files

### `task_plan.md`
```markdown
# Run record - plan: docs/plans/2026-10-01-archived-orders.md

Base commit: <sha>   Branch: plan/archived-orders   Worktree: <path>
Started: <YYYY-MM-DD HH:MM>   Baseline: <command> -> <result>
Model/session: <model name or session id, if known>

| Task | Title | Status |
|---|---|---|
| 1 | <component> | complete |
| 2 | <component> | in progress |
| 3 | <component> | pending |
```
Statuses: pending, in progress, complete, blocked, skipped.

### `progress.md` (append-only, completed tasks only)
```
Task 1: complete (commits a1b2c3d..d4e5f6a, tests: ./gradlew test --tests com.acme.orders.OrderServiceTest -> 4 passed)
```

### `findings.md` (append-only)
```
Ruling (Task 2): plan names OrderMapper.toDto; code has OrderMapper.map - used map, same behavior - low, one rename if wrong
Ruling (Task 2): plan's Expected text names the old export; with the Task 1 ruling the failure is a different message - recorded the failure seen - low, none
Blocked (Task 4): plan step 3 runs a migration on the shared dev database (stop 1) - needs a human decision
Outside scope: OrderService.cancel has no test (not in this plan)
```

## Resuming
1. `cd` to the worktree (`git worktree list`).
2. Read `task_plan.md`, `progress.md`, `git log --oneline <base>..HEAD`.
3. First task without a `complete` line is next. If its work is partly done, inspect `git status` and `git diff`, return to the last green state, and finish it.
4. `findings.md` is only ever appended to, including when resuming.
5. Never trust memory of what was done over these three sources.

## Hooks that back the four stops (recommended, not installed by this skill)
- A destructive-command guard that denies `git push`, `git reset --hard`, force flags, `rm -rf` outside the worktree, and database or cloud write commands.
- A protected-file guard for `.env`, keys, CI and deployment configuration.
- A branch guard that blocks commits on `main`, `master`, `develop` and release branches.
- In unattended mode, a journal of every block so a human can see what a skipped task needed.
These mirror the project's existing guard hooks; the skill's instructions hold even without them.

## Cleanup (for the user to run, never the skill)
```
git worktree remove .worktrees/<slug>
git branch -d plan/<slug>        # only after the work is merged or abandoned
```

## Extra folder for subagent-driven runs
`docs/plans/<plan-basename>.run/work/` (untracked, like the rest of the run folder) holds the files that pass between agents: `task-N-brief.md`, `task-N-report.md`, `task-N-review.md`, `task-N-package.diff`. They are working files; the ledger is `progress.md`. In subagent-driven runs each ledger line also ends with the review result: `, review clean)` or `, <K> parked)`.
