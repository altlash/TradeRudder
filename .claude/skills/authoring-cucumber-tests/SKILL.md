---
name: authoring-cucumber-tests
description: Writes and maintains Cucumber (JVM) acceptance tests - feature files, step definitions and Spring glue - from approved Given/When/Then scenarios, on Maven or Gradle. Reuses existing steps before adding new ones, runs the scenarios red then green, and reports flaky patterns such as sleeps, shared state and clock dependence with suggested fixes. Use when implementing approved scenarios, adding or changing features or steps, running or debugging Cucumber tests, or reviewing the suite for duplicate steps and flakiness. Does not install Cucumber; if it is missing, stop and say so.
metadata:
  version: "1.2"
---

# Authoring Cucumber tests

Turn approved scenarios into running Cucumber tests, reuse what already exists, and keep the suite free of flaky patterns. Unit-level red-green work inside the implementation belongs to the test-first development skill; this skill owns the scenario layer.

## 1. Inputs and stop conditions

You need approved scenarios (Given/When/Then text from the user, a ticket or a scenarios document). Without them, ask for them or ask whether to draft candidates for approval. Do not invent requirements. A requirement mentioned in passing ("also reject zero items") is not an approved scenario: propose it with scenario text and ask. A plain "how do I run X" question needs only a short answer, not the full report in section 9.

If the repository has no Cucumber dependency, or no runner (a suite class, a JUnit 4 runner class or engine configuration), stop. Say Cucumber is not set up here and that a project setup step must add it first. Do not add dependencies or restructure the build on your own.

## 2. Orient first (read before writing)

Find and note:
- **Build tool:** `pom.xml` (Maven) or `build.gradle` / `build.gradle.kts` (Gradle), and the wrapper (`./mvnw`, `./gradlew`) if present.
- **Runner style:** JUnit Platform (a `@Suite` class with `@IncludeEngines("cucumber")`, or `cucumber-junit-platform-engine` alone) or legacy JUnit 4 (`@RunWith(Cucumber.class)` with `@CucumberOptions`). Follow what exists. Use the JUnit Platform style only for a brand-new setup. If legacy, mention migration as a separate task and do not start it.
- **Layout:** where `.feature` files live (usually `src/test/resources/features`), the glue package, the naming of feature files and step classes, `junit-platform.properties` or `cucumber.properties`.
- **Spring wiring:** a class annotated `@CucumberContextConfiguration` with `@SpringBootTest`, and how the database and external services are handled in tests.
- **Existing steps:** list every step definition with its expression and class (`grep -rn "@Given\|@When\|@Then\|@And\|@But" src/test`).
- **Tags in use** and the project's test command (check the build file or README).

## 3. Scenario authority

Implement the approved scenarios as written. Do not change their wording, merge or split them, or add new ones without a yes. When you see a gap (an edge case, a missing error path, a wording that cannot be automated), write the proposal down as a short list: the scenario text, why it matters, and what it would cost. Ask for approval, then add only what is approved. If nobody can answer, implement only what was approved and put the proposals in your final report.

If the approved text overlaps the Background or leans on it (a scenario that restates a Given the Background already supplies, or depends on data it creates), implement as written and mention it in the report; changing either needs approval. Tags on existing scenarios (for example `@smoke`) also change the approved files, so propose them first.

Feature-file style: one behavior per scenario, names that state the outcome, business language instead of UI or technical words, a short Background only for setup every scenario needs, Scenario Outline only when the rows are the same behavior with different data.

## 4. Reuse before writing

For each step in the approved scenarios:
1. Search the existing step expressions for one that means the same thing. Use it, even if the scenario wording differs slightly, only when the user has approved rewording; otherwise write the new step as a thin expression that delegates to the same helper method.
2. If an existing step is close, prefer a Cucumber expression with a parameter over a second near-duplicate.
3. Only when nothing fits, add a step. Put it in the step class for its domain (not one giant class), keep the body short, and move logic into helpers or page-like client classes.

Report the result per scenario: steps reused, steps added, and any near-duplicates you found. Do not rewrite existing steps that other features depend on unless asked. If existing steps keep state in a static field, do not add new static state: reuse the existing holder so the new steps work with the old ones, and report it as a flaky pattern with the scenario-scoped fix as a proposal.

## 5. Default level: the API boundary

When the repository has no established pattern, write steps at the API boundary: start the Spring application context with a random port (`@SpringBootTest(webEnvironment = RANDOM_PORT)`), call the HTTP endpoints, and assert on responses and on what landed in a real database (Testcontainers, or an in-memory database if that is what the project uses). Fake only external services you do not own (for example with WireMock). Do not call service classes directly from steps, do not mock the database, and do not drive a browser unless the repository already does. Follow the existing level when there is one. See `references/spring-steps.md`.

## 6. The loop

1. Write or update the feature file with the approved scenarios.
2. Run the feature and confirm the new scenarios fail **for the right reason**: steps are defined, and the failure is the missing behavior. Undefined or pending steps, a glue or context error and a wiring exception are not a valid red. Fix those first. Show the failing scenario names and messages before writing production code. If you cannot run the build at all (no network, no build tool), write the feature and steps, leave production code alone, and report plainly that nothing was run, what you checked by reading (step expressions against scenario text, endpoints against the controllers), and the exact commands to run for red and green. Never claim a red or green you did not see.
3. Implement the behavior with unit-level red-green cycles (follow the test-first development skill if it is available).
4. Re-run the feature until green, then run the whole Cucumber suite and the wider build test task so nothing else broke.
5. Commit the feature, steps and code together only when the plan, user or repository workflow calls for it, in the repository's commit style. Never commit a red scenario as done.

Run commands for Maven, Gradle and legacy runners are in `references/running.md`. Read it before running a single scenario or a tag filter. Check that a tag exists before filtering on it; a filter that matches nothing is a finding, not a pass. If the question is about a different build tool than the repository's, answer from the reference and change nothing.

## 7. Review mode: reuse and flakiness report

When asked to review or clean up the suite (or when you notice problems while working), produce a report and stop for approval before changing anything. The report is the deliverable; when nobody is there to approve, end with the proposed fix groups and change nothing. If you could not run the suite, say the findings are from reading only (static) and that the unused-step list comes from search, not from the usage plugin.

Format: for each finding, severity (High: a scenario can pass wrongly or fail at random; Medium: slow, brittle or hides failures; Low: style and duplication), file and line, the pattern, why it matters, and the suggested fix. Then fix groups that can be approved one at a time. Edits to approved scenario text, the Background or tags need the scenario approval in section 3; edits to build files need their own yes.
- **Correctness and weak assertions:** a scenario that may check the wrong thing, setup steps that ignore error responses, steps that assert only a status code, money compared as doubles with a tolerance.
- **Duplicate and near-duplicate steps:** same meaning, different wording; unused steps (use the `usage` plugin or a dry run, see `references/running.md`); steps doing too much.
- **Flaky patterns:** see `references/flaky-patterns.md`. For each finding give file and line, the pattern, why it flakes, and the suggested replacement.
- **Structure:** oversized Background, scenarios that depend on each other, feature files that mix many behaviors.

Order findings by likely harm. Apply fixes only after approval, one group at a time, re-running the suite after each group. A refactor of steps must not change what any scenario checks.

## 8. Red flags

- A scenario passes the first time you run it with no production change: find out why before going on (the step may assert nothing).
- A step that only logs or returns without asserting.
- `Thread.sleep` or a fixed timeout added to "make it pass".
- Editing scenario wording to fit an existing step without approval.
- Adding Cucumber dependencies or changing the runner style yourself.
- Making a scenario green by loosening its assertion.

## 9. Report

Finish with: scenarios implemented, steps reused and added, the commands you ran and their results (counts of passed, failed, skipped), proposals waiting for approval, flaky patterns noticed, and anything you could not run.
