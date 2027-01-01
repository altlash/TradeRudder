# Recommendations (DRAFT, awaiting approval; nothing below is installed or created yet)

Versions are in versions.md (all [looked up] 2026-12-30). Component findings are in review-*.md (reviewer output, second-hand for some; scripts get read by me in phase 6 before planning).

## A. Stack and layout
Support level: Java/Spring/Gradle and React/TS are PARTLY covered by components (hooks and skills exist, none ever run on a Java/Gradle + React monorepo). Postgres, OpenAPI, Playwright, Docker Compose are scaffolded from official tools; components barely cover them.

| # | Item | Recommendation | Why / alternative |
|---|---|---|---|
| A1 | Language/runtime | Java 25 (LTS) via Gradle toolchain; Spring Boot 4.2.1; Gradle 9.9.4 wrapper | latest LTS per CLAUDE.md. JDK 25 is not installed (17, 21 are). Installing a JDK is a global install: either Gradle toolchain auto-download (writes to ~/.gradle) or you run `brew install --cask temurin@25`. Alternative: Java 21 now (installed), but CLAUDE.md says latest LTS |
| A2 | Database | PostgreSQL 18.7 (Docker image), Flyway (Boot-managed 12.11.0) | Boot manages Testcontainers 2.0.5, JUnit 6.1.3, pg driver 42.7.15 |
| A3 | Layout | Monorepo: backend/ (Gradle multi-module, dev.altlash.trading), frontend/ (Vite), contracts/openapi.yaml, docs/, docker-compose.yml; no infra/ yet | approved. Backend modules in the skeleton: only empty-but-compiling `domain`, `web` etc. as needed to prove the build (final module list decided in plan) |
| A4 | Scaffolding | Spring Initializr (start.spring.io) for backend; `npm create vite@latest` (react-ts) for frontend | official tools; Initializr is a network call, no secrets sent |
| A5 | Frontend | React 19.3.1, TypeScript 7.1.2 (fall back to 6.x if a tool breaks), Vite 8.4.6, npm | npm because it is installed; pnpm is not |
| A6 | Compose | docker-compose.yml with postgres:18.7, dev-only placeholder credentials via .env.example | approved |

## B. Tests (all levels, as you asked)
| # | Level | Setup | Proof test |
|---|---|---|---|
| B1 | Backend unit | JUnit 5 (Boot-managed) | trivial passing test |
| B2 | Backend integration | Testcontainers 2.0.5 Postgres + Spring Boot `@ServiceConnection` | context starts, Flyway runs on real Postgres |
| B3 | Acceptance | Cucumber JVM 8.1.0 on JUnit Platform, Spring glue, fake-broker-ready steps | one trivial scenario |
| B4 | API contract | springdoc 3.3.1 generates spec; test compares to contracts/openapi.yaml; frontend types via openapi-typescript 7.13.0; mocks via msw 3.0.13 validated against spec | one health endpoint |
| B5 | Frontend unit | Vitest 5.1.2 + Testing Library 16.3.3 + jsdom | one component test |
| B6 | Browser e2e | Playwright 1.66.1 against Vite dev server + backend (fake broker profile) | one smoke test; excluded from Vitest |
| B7 | Coverage | JaCoCo 0.8.16 and Vitest coverage, REPORT ONLY | no thresholds (your choice) |
Not set up (your choices): ArchUnit, coverage thresholds, CI. Test setup comes from official docs and looked-up versions, not from the Project Setup skill (reviewer: its Java snippets were never compiled and it does not cover multi-module Gradle, Vite, Playwright or Postgres Testcontainers code).
Definition of done (approved) will be written to docs/definition-of-done.md for the Definition of Done Verifier skill.

## C. Quality, versioning, git, docs
| # | Item | Recommendation |
|---|---|---|
| C1 | Format/lint | Backend: Spotless 8.12.0 with google-java-format (same formatter as the Format-on-Edit hook). Frontend: Biome (pinned) |
| C2 | Type check | tsc via `npm run typecheck` |
| C3 | Versioning | SemVer, start 0.1.0; version in backend/gradle.properties and frontend/package.json; Conventional Commits; no changelog yet |
| C4 | Git | `git init -b main`; one initial commit at the end (after verification passes); .gitattributes (LF); suggested later branching: short-lived feature branches, plan/<slug> branches from the executors. Remote, branch protection: manual follow-ups |
| C5 | License | none now (your choice); recorded in docs/decisions/ with the GitHub-picker vs no-commercial-use conflict |
| C6 | CI, Dockerfile, Terraform/AWS | deferred; each recorded as a future decision in docs/decisions/ |
| C7 | Docs | README.md (what it is, commands, "not financial advice"), extend CLAUDE.md with commands/conventions (existing rules untouched), docs/decisions/ records, docs/definition-of-done.md |

## D. Agentic components
Overall: no component is `stable` (the index has 0 stable). Almost everything is incubating or idea, untested on a real Java/Gradle + React project and untested in a live session; test claims are mostly same-family subagent runs on tiny invented repos. You said you will review maturity as you go, so this is the baseline. Warnings below are the notes' own claims as relayed by reviewers.

### D1. Skills (copied from notes by script, never retyped; each MIT/Apache notice kept in .claude/THIRD_PARTY_NOTICES.md)
| # | Skill | Maturity | What it does here | Warning / adaptation |
|---|---|---|---|---|
| S1 | Requirements to Scenarios | incubating | interviews you, writes Draft Given/When/Then for broker/ledger/guardrail rules | Warning: incubating, never run with a live requester. MIT (mattpocock) |
| S2 | Design Brainstorm | incubating | design gate before building; attended only (no unattended branch) | Warning: incubating. MIT (obra) |
| S3 | Spike and Decision Record | incubating | library/broker-SDK choices to decision records | Warning: incubating. Writes docs/adr/ by default: copy edited to docs/decisions/ |
| S4 | Implementation Plan | incubating | the plan-first artifact in docs/plans/ | Warning: incubating. Every task has a commit step: conflicts with "do not commit unless asked" (decision D4) |
| S5 | Test-Driven Development | incubating | red-green-refactor | Warning: incubating; Java/React instructions untested, names Jest not Vitest |
| S6 | Cucumber BDD | idea (ready to try) | authors Cucumber tests; stops if Cucumber missing (kickoff installs it) | STRONG WARNING: still an idea; no Cucumber scenario was ever executed by it. Pros: complete note, Gradle + Spring covered. Cons: first real use expected to need wording fixes in references/running.md |
| S7 | Inline Plan Execution | incubating | default executor in a git worktree | Warning: incubating; needs git (initial commit), clean tree, worktree; resume untested; commits locally on plan/<slug>; fresh worktree lacks node_modules/Docker state |
| S8 | Code Review | incubating | independent reviewer subagent on a diff | Warning: incubating; subagent dispatch never exercised; dirty tree makes it ask (could stall unattended) |
| S9 | Definition of Done Verifier | incubating | pre-commit done check against docs/definition-of-done.md | Warning: incubating; Gradle commands untested |
| S10 | Systematic Debugging | incubating | root cause before fix | Warning: incubating |
| S11 | Library Docs Lookup | incubating | version-exact docs before using an API; writes docs/lookups/ | Warning: incubating; Gradle lookups untested; whether to commit docs/lookups/ is open |
| S12 | Design Review | idea (ready to try) | reviews guardrail/ledger/order-retry designs pre-code | STRONG WARNING: still an idea; independence unverified. No money/ledger overlay |
| S13 | Lightweight Threat Model | idea (ready to try) | STRIDE for auth, broker credentials, order endpoints | STRONG WARNING: still an idea; ratings are model judgment, human should review |
Optional (say if you want them): S14 Vertical Slice Task Breakdown (incubating; assumes junior dev, ~2-day slices, feature flags: may be excessive); S15 Subagent-Driven Execution (incubating; the less proven executor; supervised trial only).
Alternatives named: executors (S7 default, S15 optional); reviews (S8 over Mentoring Code Review); Planning with Files is redundant with S7's run record.

### D2. Hooks (script text read by me in phase 6 before planning; entries merged into .claude/settings.json)
Hooks run automatically and can block edits and commands. Reviewers flagged: none was ever run in a live Claude Code session or on this Mac's bash 3.2. Fails-closed hooks deny everything if jq is missing (jq is present).
| # | Hook | Maturity | What it does here | Warning / adaptation |
|---|---|---|---|---|
| H1 | Secret & PII Exposure Guard | incubating | blocks secrets/PII entering context or files; serves the public-repo rule | Warning: incubating, 60 scripted cases, no live run. Expect false positives (fixture JWTs, test cards, quoted passwords). Add Alpaca key pattern + fake-credential convention |
| H2 | Destructive Command Guard | incubating | denies irreversible commands | Warning: incubating. Denies git commit/push on main: conflicts with the initial commit (see D5). Scrub other-project wording |
| H3 | Protected File Guard - Java | idea (ready to try) | blocks hand edits to gradle.lockfile, wrapper properties, build/generated, .git | STRONG WARNING: still an idea. If it misfires it blocks legitimate edits; it tells Claude what to do instead. Paths adapted to backend/ and Flyway |
| H4 | Protected File Guard - TypeScript | incubating | blocks lockfiles, node_modules, dist, generated | Warning: incubating. Many Expo/RN rules irrelevant; add contracts/openapi.yaml and generated client |
| H5 | Format on Edit - Java (google-java-format) | idea (ready to try) | formats edited .java files | STRONG WARNING: still an idea. Rewrites files after edit (next Edit old_string may not match); needs a pinned jar downloaded into .claude/hooks/lib/ (gitignored, with download script). Alternative: jfmt (not ready) |
| H6 | Format & Lint - Biome | idea (ready to try) | formats/lints edited frontend files | STRONG WARNING: still an idea. Rewrites files; pin Biome (JSON reporter experimental). Alternative: Prettier+ESLint (never both) |
| H7 | Type Check - TypeScript | incubating | new tsc errors after edits, handles Vite project references | Warning: incubating; feedback only, cannot block |
| H8 | Test on Edit - TypeScript | incubating | runs related Vitest tests after edits | Warning: incubating; e2e specs must be excluded from Vitest |
| H9 | Test Gate (Java and TypeScript) | idea / incubating | blocks stopping while tests/typecheck are red | STRONG WARNING (Java is an idea): a misfire can hold a session up to 3 extra rounds (more tokens) and up to ~9 min per Stop; with the monorepo layout it silently passes unless patched. Attended escape: SKIP_TEST_GATE=1. I will verify by running it that it really runs |
| H10 | Session Start Context (Java + TypeScript) | idea / incubating | prints build commands and git line at session start | Warning; low value, cheap. Helper libs needed by other hooks |
| H11 | Overnight Mode libraries + inert hooks (run-journal, stop-gate, journal-cli, overnight-session-start, overnight-guard) | idea | foundation for unattended runs; inert unless CLAUDE_OVERNIGHT=1 | STRONG WARNING: still an idea. Its session-start rules text tells Claude to commit (conflicts with CLAUDE.md): edited |
| H12 | Tool Use Audit Log | idea (ready to try) | JSONL of every tool call, for reviewing unattended runs | STRONG WARNING: still an idea. Logs full Bash commands and written content: log goes outside the repo (~/.claude/audit-logs/) |
| H13 | Auto-Commit Checkpoint | idea (ready to try) | snapshots tracked files as hidden refs after each turn; makes no branch commits | STRONG WARNING: still an idea. Optional; untracked files not captured; refs accumulate; little value until the repo has commits |
| H14 | Notification Hook | idea (ready to try) | macOS notification when Claude needs you; settings.local.json only | STRONG WARNING: still an idea. Optional, attended only; no Slack webhook |
Alternatives not chosen: jfmt, Prettier+ESLint. Usage-log hook: excluded (installed at user level).

### D3. Deferred, held or rejected (not in the skeleton)
| Item | Reason |
|---|---|
| Overnight launcher, launchd job, bypassPermissions, queue, push step, Slack | idea, never run with real claude under launchd; bypassPermissions means hooks are the only guardrail; brokerage code; commits/pushes conflict with CLAUDE.md. Revisit after a daytime dry run, working Java gate, and a recorded decision |
| Plan Completion Gate, Plan Re-injection | idea; only useful once plan skills and overnight are in use; Stop-block stacking can exceed Claude Code's cap. Add with the launcher |
| Test on Edit - Java, Format & Lint - Java (Checkstyle), Lint Feedback | need Checkstyle config / fast unit tests separate from Testcontainers; later |
| Dependency Vuln Scan (Java, TS) | never run with real plugins; better as CI/scheduled scan |
| Branch Guard | note has no script (0 code blocks): not ready |
| Migration Safety, Test Gap Analysis, Browser Verification, Frontend Design, PR Description, Convention Extractor, Dependency and CVE Triage, Project Setup | later: need first migration / JaCoCo+PIT / working UI / GitHub remote / more code / lockfile+scanner; Project Setup not usable as test-setup source |
| Behavioral Guardrails | HOLD: NOTICE has an unresolved placeholder copyright line; repo may go public; duplicates CLAUDE.md |
| Planning with Files | idea, redundant with the executors' run record |
| ArchUnit, Pact skill | your decisions |

### D4. What no component covers (needs your decision)
Nothing mechanically enforces: paper/dry-run default and "never enable live trading"; "never call a real broker from a test"; BigDecimal money, injected Clock, guardrail-service-only ordering; "do not commit unless asked"; the CLAUDE.local.md reference-engine rule. Options: (a) leave to CLAUDE.md + review for now (matches your ArchUnit skip), (b) I write one small project-specific PreToolUse hook (deny edits that flip a live-trading flag or point at a live broker URL; deny double/float in money code), written test-first and marked as new, not from the component repo.

## E. Decisions needed from you
D1 Hook monorepo roots: Java and TS hooks detect the build tool at the repo root only, so with backend/ and frontend/ they would silently do nothing. Recommend patching the shared helpers to read two settings (BACKEND_DIR=backend, FRONTEND_DIR=frontend) in one project config file; alternatives: put a root package.json/Gradle root (changes your layout).
D2 Executor default: Inline Plan Execution (recommended) with Subagent-Driven as optional later.
D3 docs paths: skills write docs/plans/, docs/design/, docs/lookups/; Spike copy points to docs/decisions/.
D4 Commits: allow executors/plans to commit locally on plan/<slug> branches only (never main, never pushed), or strip commit steps? Recommend allow, recorded in docs/decisions/.
D5 Initial commit vs Destructive guard: guard denies commit on main. Recommend the guard stays; the kickoff makes its one commit on main only after verification via an explicit, documented one-time bypass you approve at that point (e.g. you run `! git commit`), or we create the initial commit before hooks are registered.
D6 Overnight: skeleton includes only inert pieces; launcher deferred (see D3 table).
D7 JDK 25: toolchain auto-download or you install via brew.
D8 Optional items: S14, S15, H13, H14, the custom project-rules hook (D4b).

---
# Person's answers to decisions (2026-12-30) — recorded, final approval of the whole list still pending

Words: "For the hook roots, go with your recommendation." / "for commits, never on main, but they can push other branches to the remote. I'll have branch safeguards in GitHub to not allow direct pushes to Main." / "For the initial commit, push to a non-main branch, then do a PR to main. I can merge it in. But, if possible, it might be nice to have an initial, empty commit for main." / "I've installed Java 25 with homebrew, but I want it also added to jenv." / "For mechanical enforcement, let's not create any new skills/hooks, but rather just rely on the CLAUDE.md file." / "Let's add the optional extras as well so I can see how they behave." / Versioning: "a date format ... YYYY.MM.DD.BUILD (2026.12.29.2 would be the second build for dec 29th, 2026)".

Changes to the draft:
- C3 Versioning: CalVer YYYY.MM.DD.BUILD, BUILD = per-day counter starting at 1. Caveat: npm requires valid SemVer in package.json (no leading zeros, three parts), so "2026.12.09.1" is invalid there. Proposed: one source of truth in a root `VERSION` file; backend reads it; frontend/package.json stays `"private": true, "version": "0.0.0"`; git tags `v2026.12.30.1`. Conventional Commits kept. (to confirm)
- D1 hook roots: patch shared helpers to read BACKEND_DIR=backend, FRONTEND_DIR=frontend from one project config file. Approved.
- D4 commits: agents/executors may commit locally and push non-main branches; never commit on main. Branch protection on main is the owner's GitHub setting (manual follow-up). Recorded in docs/decisions/. Proposed CLAUDE.md line: agents never merge PRs (Destructive guard does not block `gh pr merge`). (to confirm)
- D5 initial commit: kickoff makes an EMPTY initial commit on main first (before hooks are registered, so the Destructive guard does not deny it), then creates a branch (name to confirm, e.g. `chore/initial-skeleton`) and makes the skeleton commit there after verification passes. Pushing, creating the remote and the PR are NOT done by kickoff (skill rule: never push or create a remote); they are listed as manual follow-ups.
- D7 JDK 25: already installed (Temurin 25.0.5.1 at /Library/Java/JavaVirtualMachines/temurin-25.jdk) [seen]; not yet in jenv (jenv has 1.7, 1.8, 17, 21, openjdk64-1.8). Plan item: `jenv add` it (changes ~/.jenv, requested by the person) and `jenv local` for the repo (.java-version). No Gradle toolchain auto-download needed.
- D5(old numbering 5) Mechanical enforcement: NO custom hook or skill; rely on CLAUDE.md only. Nothing added.
- D8 Optional extras: ADDED: S14 Vertical Slice Task Breakdown, S15 Subagent-Driven Execution, H13 Auto-Commit Checkpoint, H14 Notification hook (settings.local.json, no Slack webhook).
- D2 executor default (Inline), D3 docs paths, D6 overnight (inert pieces only): not explicitly answered; proposed as drafted.

---
# APPROVED 2026-12-30
Person's words: "for 1: let's just go with the semantic versioning as originally recommended. 2: that is fine for the branch name. 3: yes, go ahead and do that. Everything is approved for this stage."
Final changes: C3 Versioning is SemVer 0.1.0 as originally recommended (CalVer dropped; version in backend/gradle.properties and frontend/package.json; Conventional Commits; no changelog yet). Skeleton branch: `chore/initial-skeleton`. CLAUDE.md gets the line "Agents never merge pull requests." All other items approved as drafted, including D2/D3/D6 defaults and the added optional extras (S14, S15, H13, H14).
