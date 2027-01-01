# Build, CI and Git

**Get the evidence**
- Read the first error in the log, not the last; later errors are usually consequences.
- Reproduce locally with the same command CI runs, the same tool versions and a clean build (`./gradlew clean test`, `mvn clean verify`, a fresh `npm ci`). If it fails only in CI, compare the environment: tool and runtime versions, environment variables, time zone, file-system case sensitivity, available memory, network access, test ordering and parallelism.
- Find the last good state and bisect: `git bisect` with the failing command, or compare the last green and first red commit. Read the diff, including build files, lockfiles and configuration.
- Dependency problems: print the resolved dependency tree (`./gradlew dependencies`, `mvn dependency:tree`, `npm ls`) and look for version conflicts, transitive upgrades and duplicate classes.
- Flaky tests: run the test alone, in a loop, and in the full suite; if it fails only in the suite, look for shared state, order dependence, clock and port use, and leftover data. A retry is not a fix.

**Habits**
- Change one thing between runs and record what each run showed.
- Do not skip, delete or loosen a failing test to get the build green.
- Do not force-push, rewrite history or change shared CI configuration without the user's approval.
