# Reviewer report: planning and test-first skills (condensed; model output, verify before relying)

All 10 notes read in full by a read-only subagent. Evaluations/ is empty; none is stable. All testing was by same-family subagents on tiny invented samples; none on a Java/Gradle + React monorepo.

| Skill | Maturity | Verdict | Key caveats |
|---|---|---|---|
| Test-Driven Development | incubating | ready to try | Java/React path untested (Maven Central blocked in trial); names Jest/RTL, not Vitest; MIT (obra/superpowers) ships NOTICE |
| Cucumber BDD | idea | usable after Cucumber is set up; supervised first run | Never installs Cucumber (stops if missing); no Cucumber scenario was ever executed; no UI level; original, no NOTICE |
| Requirements to Scenarios | incubating | ready to try (attended) | Never run with a live requester; MIT (mattpocock) NOTICE; unattended output is Draft only |
| Implementation Plan | incubating | ready to try | Mandatory commit step per task conflicts with "do not commit unless asked"; writes docs/plans/; MIT NOTICE |
| Design Brainstorm | incubating | ready, attended only | Hard gate before design; no unattended branch; writes docs/design/ |
| Vertical Slice Task Breakdown | incubating | optional | Assumes junior dev, ~2-day slices, feature flag per feature (may be excessive); publish steps unexercised |
| Subagent-Driven Execution | incubating | not default; supervised trial only | Fix rounds 4-5, breaker, resume untested; token cost unmeasured |
| Inline Plan Execution | incubating | default executor, small plans first | Needs git worktree, clean tree, base commit; commits locally on plan/<slug>; recommended guard hooks not installed; resume untested |
| Planning with Files | idea | defer | Redundant with executors' run record |
| Spike and Decision Record | incubating | ready, with path override | Writes docs/adr/ (hard-coded); CLAUDE.md says docs/decisions/; needs web tools |

## Project-specific conflicts to resolve in the plan
1. **Commits:** CLAUDE.md "Do not commit unless asked" vs plan commit steps and executors' local commits on plan/<slug>. Needs a decision (allow local-only commits on plan branches, or plans omit commit steps).
2. **Git:** folder is not a repo; executors need a first commit and clean tree. Skill rule: one initial commit at kickoff (allowed by the kickoff skill).
3. **Paths:** skills use docs/plans/, docs/design/, docs/adr/; project uses docs/decisions/. Override in the installed copy of Spike (and note in CLAUDE.md).
4. **NOTICE files:** each MIT-adapted skill ships NOTICE text that must be kept (repo may go public); copy into .claude/THIRD_PARTY_NOTICES.md.
5. **Worktrees in a monorepo:** a fresh worktree lacks node_modules, Gradle/Docker state; .worktrees/ must be git-ignored (skills never edit .gitignore).
6. **Gaps:** setup of Cucumber/Testcontainers/Gradle -D forwarding (Project Setup skill, reviewed separately); independent review and done-check (Code Review, DoD Verifier); no component enforces "never enable live trading / never call a real broker from a test" mechanically; no money/Clock/idempotency knowledge in skills (CLAUDE.md carries it).

Recommended order: Requirements to Scenarios, Design Brainstorm, Spike and Decision Record, Implementation Plan, TDD, Cucumber BDD, Inline Plan Execution. Optional: Vertical Slice, Subagent-Driven Execution (supervised). Skip: Planning with Files.
