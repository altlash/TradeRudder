# Reviewer report: TypeScript and unattended-run hooks (condensed; model output, verify before relying)

11 hook notes + Overnight Playbook read in full by a read-only subagent. None of the hook notes has license/upstream frontmatter; NOTICE.md lists no hooks. Nothing stable. All tested on scratch repos (2026-09-28 to 2026-10-01), "not run in a live Claude Code session" and "not on bash 3.2" (this Mac's /bin/bash is 3.2.57).

Machine: present node 22.17.1, npm, jq, git, docker, python3, launchctl, caffeinate. Missing: pnpm, biome/tsc/eslint/prettier/vitest (project-local, arrive with npm install), osv-scanner, trivy.

## Cross-cutting problems
- **Shared lib:** most TS hooks `source` .claude/hooks/lib/detect-package-manager.sh, which is defined inside the Session Start note. Install it first or six hooks crash.
- **frontend/ subfolder problem:** Session Start, Test Gate and Dependency Scan assume package.json at CLAUDE_PROJECT_DIR; at the repo root they exit silently (Test Gate would give zero protection). Per-file hooks (Biome, Prettier+ESLint, Test on Edit, Type Check) and Protected File Guard work. Fix options: patch scripts with a frontend dir override, or add a root package.json with workspaces ["frontend"] (lower effort; lockfile at root). Decision needed.
- Hooks on one event run in parallel, unordered.

## Per hook
| Hook | Maturity | Verdict here |
|---|---|---|
| Protected File Guard - TS | incubating | ready, patch needed: Flyway folder is db/migration (singular), rule only matches migrations/; add contracts/openapi.yaml, generated client; many RN/Expo rules irrelevant |
| Format & Lint - Biome | idea | ready; preferred for Vite+React+TS; pin version (JSON reporter experimental); note install commands use pnpm, change to npm |
| Format & Lint - Prettier+ESLint | idea | alternative; never register both |
| Session Start Context - TS | incubating | ready but root-only; RN Pods logic irrelevant; says nothing about Java; defines the shared lib |
| Test Gate - TS | incubating | not ready as written for frontend/ layout; works with Vitest via package scripts (typecheck, test="vitest run"); no Java path; Playwright not run; needs lib/stop-gate.sh and run-journal.sh |
| Test on Edit - TS | incubating | ready; supports Vitest natively (vitest related); must exclude Playwright e2e specs from Vitest include |
| Type Check - TS | incubating | ready; handles solution-style tsconfig (Vite); needs typescript in frontend/; reviewer notes TS 7.0 was tested |
| Dependency Vuln Scan - TS | idea | not ready for frontend/ (audits root); warn-only; low priority |
| Plan Completion Gate | idea | defer: needs lib/run-record.sh, run-journal.sh, stop-gate.sh and the plan skills; blocks only when CLAUDE_OVERNIGHT=1 or PLAN_GATE=1; stacked Stop blocks can exceed Claude Code cap of ~8 |
| Plan Re-injection | idea | defer until plans exist; injects model-written run record as marked data |
| Overnight Mode | idea | libs (run-journal, journal-cli, stop-gate) and session-start/guard scripts are inert unless CLAUDE_OVERNIGHT=1; safe to include; SessionStart rules tell Claude to commit (conflicts with CLAUDE.md) |

## Overnight Playbook (idea, v0.1)
launchd job at 23:00 runs a launcher that runs `claude -p ... --permission-mode bypassPermissions` per queued requirement, WIP-commits, and pushes overnight/<id> branches. Hooks are the only guardrail ("a strong nudge plus an audit trail, not a sandbox"). Launcher/report scripts exist only in the playbook; never tested with real claude CLI under launchd; every setup-checklist item undone; Java baseline not built.
Risks for this project: bypassPermissions with brokerage code; headless run inherits user credentials/network (paper or live broker reachable); commits and pushes conflict with "Do not commit unless asked"; no enforcement of plan-first or of the guardrail service; gate give-up lets a red tree get committed; hooks editable in daytime.
Recommendation from reviewer: include only inert pieces now; defer launcher, plist, bypassPermissions, queue, push, Slack until a daytime dry run, a Java gate and an explicit owner decision recorded in docs/decisions/.

## Gaps (no component covers)
Java gate/format/test hooks (separate notes, reviewed by another agent); project-specific rule guard (BigDecimal money, Clock injection, no real broker in tests, no live trading, adapter-only imports); contracts/openapi.yaml vs generated types drift; Playwright and Cucumber in any gate; docs/decisions reminder.

## Decisions needed
Root package.json vs patched scripts; npm vs pnpm (only npm installed); whether any unattended or committing run is ever allowed.
