# 0003: Commit and push policy for agents

Status: Accepted

## Context
The project is developed largely by agents, some of it unattended. The owner has branch protection on `main` in GitHub and merges pull requests personally.

## Decision
- Agents may commit locally and push non-main branches.
- Agents never commit on `main`, never push `main`, and never merge pull requests.
- `main` holds one empty initial commit. The skeleton lives on `chore/initial-skeleton` and reaches `main` through a pull request the owner merges.
- Commits follow Conventional Commits.

## Consequences
Pushing, creating the remote and opening pull requests are manual steps for the owner during kickoff. Rules live in CLAUDE.md and the destructive-command guard hook.
