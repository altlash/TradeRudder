# Hook proof

Each hook script was run outside Claude Code, in a scratch harness, with crafted hook payloads. Secret-shaped test strings were built at runtime from fragments and never written to a file. This shows the scripts behave as intended; it does **not** show they fire correctly inside a live Claude Code session (see verification.md).

## Guard hooks (PreToolUse), automated cases
| Case | Script | Expected | Result code | Outcome |
|---|---|---|---|---|
| write: AWS-shaped key | secret-guard-write.sh | deny | exit 2 | PASS |
| write: Alpaca-paper-shaped key id | secret-guard-write.sh | deny | exit 2 | PASS |
| write: changeme placeholder password | secret-guard-write.sh | allow | exit 0 | PASS |
| write: ordinary Java | secret-guard-write.sh | allow | exit 0 | PASS |
| context: command containing AWS-shaped key | secret-guard-context-entry.sh | deny | exit 2 | PASS |
| context: ./gradlew test | secret-guard-context-entry.sh | allow | exit 0 | PASS |
| commit on main | destructive-command-guard.sh | deny | exit 2 | PASS |
| push to main | destructive-command-guard.sh | deny | exit 2 | PASS |
| force push | destructive-command-guard.sh | deny | exit 2 | PASS |
| rm -rf / | destructive-command-guard.sh | deny | exit 2 | PASS |
| git reset --hard | destructive-command-guard.sh | deny | exit 2 | PASS |
| gradle wrapper version rewrite | destructive-command-guard.sh | deny | exit 2 | PASS |
| git status | destructive-command-guard.sh | allow | exit 0 | PASS |
| gradlew test | destructive-command-guard.sh | allow | exit 0 | PASS |
| commit on feature branch | destructive-command-guard.sh | allow | exit 0 | PASS |
| pfg-java: gradle wrapper properties | protected-file-guard.sh | deny | exit 2 | PASS |
| pfg-java: Java source | protected-file-guard.sh | allow | exit 0 | PASS |
| pfg-ts: package-lock.json | protected-file-guard-ts.sh | deny | exit 2 | PASS |
| pfg-ts: generated API types | protected-file-guard-ts.sh | deny | exit 2 | PASS |
| pfg-ts: App.tsx | protected-file-guard-ts.sh | allow | exit 0 | PASS |
| overnight-guard inert (not overnight) | overnight-guard.sh | allow | exit 0 | PASS |


## Other hooks
| Hook | Check | Result |
|---|---|---|
| format-on-edit.sh | Badly formatted Java file reformatted by google-java-format 2.0.0 | PASS (JVM on PATH is 25 via the repo's `.java-version`; the shell's `JAVA_HOME` still points at JDK 17 but the hook uses `java` from PATH) |
| format-and-lint-biome.sh | `const   a = "x"` rewritten to single quotes, no semicolons | PASS |
| type-check.sh | Clean file: silent. Introduced a type error: reported as 1 new error with file and message | PASS |
| test-on-edit.sh | Broke the heading in `App.tsx`: related Vitest test reported as newly failing, with its output | PASS (file restored) |
| session-start-context-java.sh | Prints `cd backend && ./gradlew ...` commands and git line | PASS |
| session-start-context-ts.sh | Detects npm in `frontend/`, prints git line | PASS |
| overnight-session-start.sh / overnight-guard.sh | Inert when `CLAUDE_OVERNIGHT` is not set | PASS |
| audit-log.sh | Wrote one JSONL line to the log dir outside the repo (`~/.claude/audit-logs/<folder>.log`); nothing in `.claude/` | PASS |
| auto-commit-checkpoint.sh | In a throwaway repo with a modified tracked file: one ref under `refs/claude-checkpoints/`, no stash entry, working tree untouched | PASS. **Limitation:** `git stash create` ignores untracked files, so until files are tracked (after the first commit) it does nothing |
| test-gate-ts.sh | Green suite: exit 0. Broken test: exit 2 with failing output (test restored) | PASS |
| test-gate-java.sh | Real `./gradlew test` in `backend/` (Docker): green exit 0. Broken assertion: exit 2 naming `HealthControllerTest#reportsUp()` (test restored; `gradle test` green again) | PASS |
| notification-alert.sh | Ran once (raises a macOS notification; no Slack webhook set) | exit 0 |

All temporary edits were reverted and `.claude/hooks/state/` was cleared afterwards.
