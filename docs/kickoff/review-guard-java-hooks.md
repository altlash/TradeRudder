# Reviewer report: guard and Java hooks (condensed; model output, verify before relying)

15 hook notes read in full by a read-only subagent. None has license/upstream frontmatter; NOTICE.md lists no hooks. Only Secret guard and Destructive guard are incubating; the rest are idea. Scripts tested only on scratch repos ("not run in a live session"); this Mac's bash is 3.2.57.

## Cross-cutting
1. **Monorepo breaks all Java hooks:** detect-build-tool.sh looks only at the project root; with Gradle under backend/ Format&Lint, Lint Feedback, Test on Edit, Test Gate, Dependency Scan and Session Start's build lines silently exit 0 (Test Gate would pass every Stop without running tests: false assurance). Module paths (java_module, gradle_path) also assume repo root. Needs a configurable Gradle root.
2. **No Gradle wrapper yet**, and Protected File Guard blocks writes to gradle-wrapper.properties and Destructive guard denies `gradle wrapper --gradle-version`: wrapper must be created by the scaffolding step or the owner.
3. **Test Gate hard-requires lib/run-journal.sh and lib/stop-gate.sh** from the Overnight Mode Hook note; Secret/Destructive deny messages also reference journal-cli.sh.
4. Hooks on the same event run in parallel; deny wins.
5. **Publish safety:** Destructive guard and notes contain leftovers from other projects (sticker-asset bucket, RevenueCat, BullMQ, "client repos/engagement" wording). Scrub before committing scripts to a repo that may go public.

## Per hook
| Hook | Maturity | Verdict |
|---|---|---|
| Secret & PII Exposure Guard | incubating | ready; best tested (60 cases); expect false positives (fixture JWTs, 4111 cards, quoted passwords >=12 chars in test config, 15-16 digit ids ~10% pass Luhn); no Alpaca-specific pattern; fails closed without jq; scans args of every MCP tool |
| Destructive Command Guard | incubating | ready (147 cases); denies git commit/push on main/master (conflicts with first commit on main); denies gradle wrapper upgrade; does not block gh pr merge (Branch Guard claims it does; not backed) |
| Protected File Guard - Java | idea | ready with extensions: blocks gradle.lockfile, wrapper properties, build/generated, .git; migration protection only after origin/main has them; nothing for frontend |
| Format on Edit - Java (google-java-format) | idea | ready; needs pinned all-deps jar downloaded into .claude/hooks/lib/ (decide: gitignore + download script vs commit ~3-4MB); tested on JDK 21 |
| Format & Lint - Java (consolidated) | idea | not ready: needs Checkstyle + wrapper + root fix; later, instead of gjf+Lint Feedback |
| Format on Edit - jfmt | idea | not ready: untested CLI, needs Java 21, Eclipse profile missing |
| Lint Feedback - Java | idea | not ready; superseded by consolidated |
| Test on Edit - Java | idea | not ready: root issue; Testcontainers ITs start containers on each edit; Cucumber/JUnit 5 untested |
| Test Gate - Java | idea | not ready until overnight libs + root fix + real Gradle build; most valuable for unattended runs; up to ~9 min per Stop; SKIP_TEST_GATE=1 for attended |
| Session Start Context - Java | idea | ready after Gradle root set; defines shared helper |
| Dependency Vuln Scan - Java | idea | not ready: never run with real plugin; needs NVD key and warmed cache; better as CI/scheduled |
| Branch Guard | idea | not ready: 0 fenced blocks, spec only |
| Auto-Commit Checkpoint | idea | ready, low value now: makes no branch commits, only refs/claude-checkpoints; untracked files not captured; silent in repo with no commits |
| Tool Use Audit Log | idea | ready with log path outside repo; records full tool inputs (privacy) |
| Notification | idea | ready, attended only; put in settings.local.json; Slack webhook would send message text off-machine |

## Gaps
Frontend hooks (TS notes reviewed separately); nothing enforces paper/dry-run default, "never enable live trading", "no real broker from tests", BigDecimal/Clock/guardrail rules (need ArchUnit/Checkstyle or a custom hook), "do not commit unless asked", docs/decisions entries, or the CLAUDE.local.md reference-implementation rule.
