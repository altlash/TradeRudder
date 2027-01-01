---
name: test-first-development
description: "Enforces red-green-refactor at the unit level - write one failing test, run it and see it fail for the right reason, write the minimum code to pass, then refactor while green. Use when implementing a feature or behavior change, or fixing a bug whose cause is known, before production code is written, and whenever a plan step says write the failing test. If a bug's cause is not yet known, find it first with debugging-by-root-cause. Has examples for Java (JUnit 5, Mockito) and React (Jest, React Testing Library); the loop is the same for any stack. Characterizes untested legacy code first, but pinning down legacy behavior with no change in hand belongs to characterizing-legacy-code. Acceptance and integration tests are handled by a separate skill (authoring-cucumber-tests)."
metadata:
  version: "1.4"
  upstream: "obra/superpowers test-driven-development (MIT)"
---

# Test-first development

Write the test first. Watch it fail. Write the minimum code to pass. A test you never saw fail does not prove it tests the right thing.

## 1. The rule

**No production code without a failing test that you have seen fail.** It applies to new behavior, behavior changes and bug fixes.

Exceptions, and only these: a throwaway spike you will delete, generated code, pure configuration, a pure refactor under existing green tests, and styling or markup with no logic. If unsure, ask the user before skipping; if nobody is there to ask, choose the simplest reasonable reading, record that assumption in your notes or commit message, and go on. "It is too simple to test" is not an exception. The rule is about production code: briefly altering it to check a test (section 3) is a check, not a change.

## 2. Scope: unit level

This skill governs unit-level tests: a class or function, or a React component, with its collaborators replaced at the edges. Cucumber scenarios, integration tests and other acceptance tests belong to a separate BDD skill, if the team has one. The discipline is the same at every level: an outer scenario can stay red while inner unit cycles go red and green.

## 3. Untested legacy code: characterize first

Before changing code whose behavior has no test, pin what it does today. A file with a test for something else counts as untested for this change. Scope it to the branches you will touch and the behavior that flows through them, and stop when those paths are pinned; a handful of tests is usual, not the whole module. Callers outside the repository cannot be pinned; note that limit. Use the team's Characterization Tests skill if it has one; otherwise write tests that assert what the code does today, run them, and confirm they pass now. Do not pin the bug you were asked to fix: its failing test comes next. For each branch you will touch, briefly alter the code and confirm a test fails, then restore it at once from a backup copy or with `git checkout <file>`, and check with `git diff` that the file is back to its original. One alteration per touched branch is enough. Characterization tests are meant to pass immediately; that is their phase, not a mistake. Then make your change test-first as below.

## 4. The cycle

**Red: write one failing test.**
- One behavior per test; the name says what should happen (if the name needs "and", split it).
- Arrange, act, assert. Use real objects; replace only the edges (database, network, clock, third-party services) with mocks or fakes.
- Copy the level and style of the nearest existing test in the repository. Find the real test command in the build file or README.
- Java: JUnit 5, with the assertion and mocking libraries the repository already uses (for example AssertJ and Mockito). Run one class or method through the build tool, for example `./gradlew test --tests 'com.acme.FooTest'`.
- React: Jest and React Testing Library. Query by role or label, act with user events, assert what the user sees, not component internals. Run one file, for example `npx jest path/to/file.test.js`.

**Verify red (mandatory).** Run that test and read the output. Put a table of inputs through one test (`test.each`, a parameterized JUnit test) rather than one cycle per input. It must fail, for the expected reason: the behavior is missing. A typo, a missing import or a compile error is not a valid red. If the code does not compile because the method or class does not exist, add the smallest stub (a signature that returns a default or throws), then see the assertion fail. Before writing any production code, show the user the test name and the failure message, in the session output if nobody is watching. If a new-behavior test passes at once, find out why: the test may be wrong (fix it), or an earlier cycle may already have produced the behavior. In that case keep it as a regression guard and say so; do not invent production code just to make it fail.

**Green: write the simplest code that passes.** Nothing extra, no options nobody asked for, no changes to other tests.

**Verify green.** Run the test, then the wider set around it (the class, the package or the file) and read the output. Everything passes, with no errors or warnings beyond those that were there before you started.

**Refactor, only while green.** Remove duplication, improve names, simplify. Run the tests after each step. No new behavior.

**Repeat, one behavior at a time.** List the cases first (the main path, edges, errors), note any you are deliberately leaving out, and take them in order. Do what was asked; mention neighboring cases you did not cover rather than widening the change.

## 5. Bug fixes

Reproduce the bug with a failing test that captures the reported symptom, see it fail for that reason, then fix it. The test stays as the regression test. If the symptom bundles several behaviors, run one cycle per behavior and add the symptom test last, proving it red against the old code: run it with the fix put aside (stash only the production file with `git stash push -u -- <file>`; `-u` also covers a new file, and new test files outside the pathspec stay put), or note that a red run against the unmodified code counts. If you cannot reproduce it in a test, say so and find the seam (what input or state triggers it) before changing code; if the cause is unclear, investigate systematically before guessing at fixes.

## 6. If you already wrote the code

Do not keep it "as a reference" or adapt it while writing tests. Put only the production change aside (for example `git stash push -u -- <file>`, where `-u` is needed if the file is new, or move it to a temporary file) and keep the tests. If the file also has untested legacy behavior, characterize the original first, then write the red tests for the new behavior, then restore the code. Write the tests one behavior at a time, seeing each fail against the code without the feature, then restore the code and run everything. Tell the user you are doing this, and report what the tests found, whether or not they found a bug. Do not delete work that is not backed up.

## 7. Hooks, evidence and commits

If the project runs a test-on-edit hook, it may print that a test is "still failing, as before". That is normal in the red phase, but hook output is not your evidence: run and read the test yourself. A compile or setup error is never an intentional red. Show the failing output in the session before writing code; a pasted excerpt with the test name and message is enough. Commit only when the plan's commit step, the user or the repository workflow calls for it (if the user says not to commit, do not), following the repository's commit style: one commit after green holding the test, the code and any characterization tests. Never commit a red state.

## 8. Good tests

| Quality | Good | Bad |
|---|---|---|
| Minimal | One behavior | "validates email and domain and whitespace" |
| Clear | The name says what should happen | "test1" |
| Shows intent | Demonstrates the API you wish you had | Obscures what the code should do |
| Honest | Fails when the behavior breaks | Mocks so much it only tests the mocks |

## 9. When stuck

| Problem | What to do |
|---|---|
| You do not know how to test it | Write the call you wish you had, then the assertion first; ask the user, or note your assumption if nobody is there |
| The test is very complicated | The design is too complicated; simplify the interface |
| You must mock everything | The code is too coupled; inject the dependencies |
| The setup is huge | Extract helpers; if still huge, simplify the design |

## 10. Rationalizations

| Excuse | Reality |
|---|---|
| "Too simple to test" | Simple code breaks; the test takes seconds. |
| "I'll add tests after" | Tests written after pass at once, which proves nothing, and tend to describe what the code does, not what it should do. |
| "I already tested it by hand" | Hand testing leaves no record and is not repeatable. |
| "Setting this work aside is wasteful" | Stash it and restore it after the test fails. Keeping untested code is the real cost. |
| "I need to explore first" | Fine: explore, throw the exploration away, then start test-first. |
| "The test is hard to write" | The design is hard to use. Listen to the test. |
| "This case is different" | That thought is the warning. Follow the rule. |

## 11. Before you call it done

- [ ] Every new behavior has a test
- [ ] You saw each new-behavior test fail, for the expected reason, before writing the code (characterization tests and regression guards are the stated exceptions)
- [ ] You wrote the minimum code to pass each one
- [ ] The wider tests pass, with clean output
- [ ] Mocks are used only at the edges
- [ ] Edge cases and error paths are covered
- [ ] Legacy code you changed was characterized first
