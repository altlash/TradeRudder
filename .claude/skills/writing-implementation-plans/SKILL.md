---
name: writing-implementation-plans
description: "Converts an approved design, spec or ticket into a step-by-step implementation plan of small test-first tasks, each naming exact files, complete code, exact commands and expected output, precise enough for a fresh agent or a junior developer to execute without improvising. One plan covers one ticket or slice in one repository. Saves it to docs/plans/ with checkbox steps, checks it against the spec, and stops. Use when a design or ticket is approved and implementation is about to start, or when the user says write a plan, implementation plan, plan this ticket, or break this ticket into steps. Not for splitting an epic or story into several tickets (use slicing-work-vertically) or for long work with no approved design (use planning-long-work)."
metadata:
  version: "1.3"
  upstream: "obra/superpowers writing-plans (MIT)"
---

# Writing implementation plans

Write the plan for an engineer who is skilled but knows nothing about this codebase. Every task says what to create or change, shows the code, gives the command that proves it, and says what output to expect. The plan does the thinking so that executing it is mostly typing and running tests.

## 1. Check the inputs

You need two things. First, an **approved design** (a design document marked approved) or a **ticket with acceptance criteria**. If you have neither, stop and say design comes first (a design skill, if the team has one); do not plan a guess. A request that is both undesigned and spans repositories gets designed first, then one ticket per repository. If a ticket has no acceptance criteria, ask for them.

Second, **read access to the repository**. If you cannot read it, stop and ask the user to attach it or paste the relevant files (the build file, the code being changed, a neighboring test, the README). Do not write placeholders or guessed paths. Only if the user explicitly asks for a provisional outline anyway, write one, label every unconfirmed name, and say plainly that it is not executable.

Read before writing: layout, build files, test setup, neighboring code, and how commits and formatting work here.

## 2. Scope: one ticket, one repository

One plan covers one ticket or slice in the repository where it will be built. If the work touches several repositories, plan only the part for this repository, and record the dependency in the plan header: what the other repository or ticket must provide, the exact contract you are assuming (parameter names, defaults, response shape), and how this plan copes until it lands (mock the contract in tests, or keep the change behind a flag). The backward-compatible contract change ships first. If it is several independent subsystems, or would need far more tasks than a reviewer can hold in mind (roughly a dozen), stop and suggest splitting it first.

## 3. Map the files before the tasks

List each file to create or change and its one responsibility. Follow the existing patterns and package layout; restructure only where the work needs it. Small focused files are easier to edit correctly. This map decides how the work divides into tasks.

## 4. Size the tasks and steps

A task is the smallest unit that has its own test cycle and could be reviewed on its own. Keep a behavior's tests and its implementation in the same task, so every failing-test step fails for a real reason. Fold setup, configuration, scaffolding and docs into the task that needs them, and update existing tests broken by a signature change in the task that changes it. Each task ends with an independently testable result. For work that is not test-driven (configuration, a migration, infrastructure), replace steps 1 and 2 with a step that states the verification: the build, a lint, a dry run or a manual check, with its expected result. For a change of a few lines, write one task and drop Architecture and Tech stack from the header; Unverified and Dependencies stay, and may say "none". Each step is one action of 2 to 5 minutes: write the failing test, run it and see it fail, write the minimal code, run it and see it pass, commit.

## 5. Ground everything in the repository

Before you write a path, class, method signature or command into the plan, confirm it: open the file, find the build task or script that runs the tests, find the neighbor to imitate. Never invent names or commands. If something cannot be confirmed, put it in an **Unverified** list at the top of the plan and add an early step that resolves it. Write code in the style of the surrounding code, using the formatter and lint rules the repository already uses; if existing files are not formatter-clean, keep the diff minimal and note it. Refer to code by class, method or symbol, not line numbers, which go stale as earlier tasks edit the file. Match the test level of the neighbors, and add a web-layer or integration test where the behavior depends on request binding or wiring that a unit test skips. If code the change depends on is missing from what you can read, list it under Unverified and add an early step to confirm it. A test that cannot compile without the new code fails at compile time; that counts as the expected failure. If you cannot run commands in this session, write expected output as the kind of failure or success you predict and mark it unconfirmed.

## 6. Plan format

Header:

```markdown
# <Feature> implementation plan

> For agentic workers: run this plan task by task. If the team has an execution
> skill (executing-plans-inline or executing-plans-with-subagents), use it; it keeps
> progress in its own run record and leaves this file unchanged. Otherwise follow
> the tasks in order and tick each checkbox.

**Goal:** one sentence
**Architecture:** two or three sentences
**Tech stack:** languages, frameworks, test tools, as found in the repo
**Spec:** path or ticket key (executors read both)
**Written against:** repository commit or branch, or "no version control"
**Dependencies:** other repositories or tickets and the contract assumed, or "none"
**Unverified:** anything not confirmed in the repo, or "none"

## Global constraints
Project-wide rules with exact values (versions, formatter, naming, build and test commands), one per line.
```

Task:

```markdown
### Task N: <component>

**Files:** Create `path`; Modify `path` (class or method); Test `path`
**Interfaces:** Consumes: exact signatures from earlier tasks. Produces: what later tasks use.

- [ ] **Step 1: Write the failing test** (complete test code)
- [ ] **Step 2: Run it and see it fail.** Run: `<exact command>`. Expected: <failure message>
- [ ] **Step 3: Write the minimal implementation** (complete code)
- [ ] **Step 4: Run it and see it pass.** Run: `<exact command>`. Expected: <success output>
- [ ] **Step 5: Commit** (files and message, following the repo's commit style)
```

## 7. No placeholders

These mean the plan has failed: "TBD", "TODO", "implement later", "add error handling", "handle edge cases", a test step with no test code, "similar to Task N" instead of the code, a step that describes code without showing it, or a type, function or method that no task defines. Every step that runs something has an exact command and an expected result.

## 8. Check the plan before handing it over

1. **Coverage:** for each requirement or acceptance criterion, name the task that implements it and the test that proves it; add tasks for gaps. Keep a short coverage list at the end of the plan.
2. **Placeholders:** scan for the phrases above.
3. **Consistency:** names, signatures and fields match across tasks and against the code you read; every consumed interface is produced by an earlier task.
4. **Commands:** every command is one the repository can run.

Fix problems inline. No second review is needed.

## 9. Save and stop

Save to `docs/plans/YYYY-MM-DD-<topic>.md` (create the folder if needed), or the team's own location and naming. Do not commit it unless asked. Report the path and ask which way to execute: inline in this session, or one fresh subagent per task with reviews, naming the matching skills if the team has them (if it has none, offer to work through the tasks inline). If the user asked you not to save files, print the plan and say where it would go. Then wait. Do not start implementing.

## 10. Red flags

| Thought | Reality |
|---|---|
| "The engineer will figure out the details" | The plan exists so they do not have to. |
| "I'm sure that class is in that package" | Open the file. Unconfirmed names go in Unverified. |
| "Skip the failing-run step, it obviously fails" | A test never seen failing proves nothing. Keep the step. |
| "One big task is simpler" | Split at the boundary where a reviewer could accept one part and reject the next. |
| "I'll cover the other repo in the same plan" | Each repository gets its own plan and ticket; here, record only the dependency. |
| "I can't see the repo, but I'll guess the paths" | Stop and ask for access. Guessed names make an unexecutable plan. |
| "The plan looks fine, no need to check coverage" | Map every requirement to a task and a test. |
