# Definition of done template

Copy to `docs/definition-of-done.md` in each repository and edit. The verification skill reads this file. Keep each item checkable: a command with an expected result, or something a reader can confirm in the diff.

## Default (used when a repository has no file)

1. All tests pass (project test task, no failures, tests actually ran).
2. Lint and format checks pass with no errors.
3. The project builds.
4. New or changed behavior has tests that fail without the change.
5. No debug output, commented-out code, or unresolved TODOs added by this change.
6. No secrets or personal data in the diff.
7. Documentation or comments updated where behavior or setup changed.

## Template

````markdown
# Definition of done

A change is ready to claim done when every item below is verified with fresh evidence.

## Commands (run from the repository root)

| Item | Gradle | Maven | npm |
|---|---|---|---|
| Unit and integration tests | `./gradlew test` | `mvn verify` | `npm test` |
| Acceptance (Cucumber) | `./gradlew cucumber` (use the project's task name) | `mvn verify -Pacceptance` | `npm run test:e2e` |
| Lint and format check | `./gradlew check` | `mvn checkstyle:check` | `npm run lint` |
| Type check | | | `npm run typecheck` |
| Build | `./gradlew build` | `mvn package` | `npm run build` |

Delete the columns you do not use. List any project-specific command here too.

## Checklist (verified by reading the diff)

- [ ] Tests added or updated for every changed behavior
- [ ] Each acceptance criterion maps to a test or a named manual check
- [ ] No new warnings from lint or the compiler
- [ ] Database changes have a migration; no manual steps
- [ ] Configuration and environment variables documented
- [ ] User-facing or API changes documented
- [ ] Changelog entry (if the project keeps one)

## Never run as verification

Deploys, releases, migrations against shared databases, infrastructure apply, publishing, pushes.
````
