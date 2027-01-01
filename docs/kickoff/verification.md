# Verification (round 1)

Verifier: a separate subagent that had not seen the work, given only the project path and `plan.md`. This is its report, condensed; it is model output, not a person's review.

| id | verdict | note |
|---|---|---|
| K1-K5 | PASS | Tools, jenv, empty initial commit on `main`, branch `chore/initial-skeleton`, ignore rules checked. "Existing .gitignore entries unchanged" could not be proven (no earlier commit). start.spring.io not re-checked. |
| K6-K11 | PASS | Gradle modules, wrapper 9.9.4, JDK 25 toolchain, 4 backend tests green on `postgres:18.7` (re-run with `--rerun-tasks`), JaCoCo report, real contract test against `contracts/openapi.yaml`. The verifier did not seed a break to prove the contract test fails. |
| K12-K14 | PASS | Build, typecheck, lint, Vitest (3 tests), Playwright smoke and coverage ran. TypeScript is 5.9.3 not 7.1.2 (ADR 0007). Generated file is `schema.ts` not `schema.d.ts`. No drift between the generated types and the spec. |
| K15 | PASS | Compose DB healthy, `bootRun` returned `{"status":"UP"}`, torn down. The user's `postgres:15` untouched. |
| K16 | PASS | README, CLAUDE.md (original rules verbatim, additions only), ADRs 0001-0007, definition of done. |
| K17 | PASS (partial) | 15 skills, names match folders. The empty-diff-vs-note clause was not checked by the verifier (the Spike edit is recorded in `components.md`). |
| K18 | PASS (minor gap) | `lib/junit-failures.py` and the jar were not listed in `components.md`. Fixed after this report. |
| K19-K20 | PASS | Syntax checks, no other-project wording, jar checksum matches `fetch-gjf.sh`, jar git-ignored. Jar file name lacks the version suffix the plan mentioned (hook and fetch script agree). |
| K21 | PASS (partial re-run) | Guards, formatter and session-start re-run independently. Biome, type-check, test-on-edit, both gates, audit and notification were not re-run by the verifier. |
| K22 | PASS | Settings valid, every referenced script exists and is executable, notification only in `settings.local.json`. |
| K23 | PASS (caveats) | No build output, state, logs or secrets staged; scanner 0 hits. `gradle-wrapper.jar` is intentionally tracked. Employer name not checked by the verifier (it does not know it). |
| K24-K26 | NOT CHECKED | Happen outside the verifier. |

## Findings and what was done
1. A checkpoint ref under `refs/claude-checkpoints/` was created by the live Stop hook. That is the hook's normal behavior; the final graph check uses `--branches`. Left in place.
2. The index was stale (progress files edited after staging). Restaged before the commit.
3. `gradle-wrapper.jar` is tracked on purpose (standard wrapper practice).
4. The destructive-command guard is live in this session. It blocked one build command that combined a clean with cache-disabling flags, and one command that only contained force-push text. The guard scans command text, so it can match text that is not a command. It is working as designed.

## Not called for by the plan
Foojay resolver plugin and tracked `gradle-daemon-jvm.properties` (needed so Gradle runs on JDK 25 although the shell's `JAVA_HOME` is 17), ADR 0007, `frontend/.gitignore`, extra `.env.example` keys, `journal-cli.sh` and `lib/run-journal.sh` (support files the hooks need), `docs/kickoff/review-*.md`.
