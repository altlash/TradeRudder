# Verification commands and pitfalls

Prefer the repository's definition of done. These are standard commands and their traps; confirm each against the project's build files before use.

## Java (Gradle)

- `./gradlew test` runs unit tests; `./gradlew check` also runs configured quality checks; `./gradlew build` assembles and runs `check`. Use the wrapper (`./gradlew`), not a global `gradle`.
- Gradle reports a task as `UP-TO-DATE` or `FROM-CACHE` when inputs did not change: the tests did not run again. If the claim needs a fresh run, `./gradlew cleanTest test` forces the test task; say that you used it.
- Read the test summary, not only "BUILD SUCCESSFUL": a project can be configured to ignore failures or to run no tests. Check counts in `build/reports/tests` or the console summary. `> Task :test NO-SOURCE` means there were no test sources: zero tests, not a pass.
- Cucumber tasks vary; use the name in the build file. Look for undefined or pending steps in the report.

## Java (Maven)

- `mvn verify` runs tests and integration checks; `mvn test` runs only unit tests. `-DskipTests` and `-Dmaven.test.skip=true` mean tests did not run; never use them for verification.
- Surefire reports "Tests run: N, Failures: F, Errors: E, Skipped: S"; read all four.

## React and TypeScript (npm)

- Use the scripts in `package.json`: `npm test`, `npm run lint`, `npm run typecheck` (or `tsc --noEmit`), `npm run build`. In watch mode (`npm test` that does not exit) use the project's CI or non-watch variant, for example `CI=true npm test` or `npm test -- --watchAll=false`, if the project documents it.
- A passing type check, lint and test run are three separate claims; a green build is a fourth.
- Snapshot tests that were updated automatically (`-u`) prove nothing; check that snapshots were not rewritten.

## Acceptance scenarios (Cucumber)

- Confirm the scenario ran: look for it by name in the report. Undefined, pending and skipped steps are not passes.
- Tags that exclude scenarios (`@wip`, `@ignore`) mean they did not run.

## Infrastructure as code

- `terraform fmt -check` and `terraform validate` are allowed read-only checks when listed; they do not show what an apply would do. Plan review is a separate skill. Never run `apply`.

## Git and the diff

- `git status` and `git diff $(git merge-base <base> HEAD)` show what changed, uncommitted changes included (`git diff <base>...HEAD` shows committed changes only). New untracked files appear only in `git status`; read them too. Note files outside the stated scope.
- Do not commit, stash, reset or checkout to "prove" anything; that changes the tree.

## Reading output

- Exit code first, then the summary line, then warnings. A command that prints errors but exits 0 is a finding.
- Flaky: re-run the failing command once; report both results.
- Redact tokens and keys from pasted output.
