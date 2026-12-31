---
name: debugging-by-root-cause
description: "Finds the root cause before any fix is proposed - reproduce, read the evidence, compare with working code, test one hypothesis at a time, then fix the cause with a regression test. Use for any bug, failing test, unexpected behavior, performance problem, or build or integration failure whose cause is not yet known, especially under time pressure or after a fix attempt did not work. A live production outage or degradation starts with responding-to-incidents. After three failed fixes it stops and reports instead of trying a fourth. Has investigation notes for Spring and Hibernate, AWS and CloudWatch, React, build, CI and Git, and configuration and concurrency bugs."
metadata:
  version: "1.3"
  upstream: "obra/superpowers systematic-debugging (MIT)"
---

# Debugging by root cause

**No fix is proposed until the root cause is found.** A fix that hides a symptom is a failure, even when the test goes green. The process is faster than guessing, including under pressure and for "simple" bugs.

## 1. When to use

Any technical problem: a bug, a failing or flaky test, unexpected behavior, slow code, a build or CI failure, an integration problem. Use it especially when time is short, when one quick fix looks obvious, when a previous fix did not work, or when you do not understand the problem.

**Check first that the workspace matches the report** (the right project and code). If it does not, stop and say so; do not investigate unrelated code.

A live production incident: stabilizing (rolling back, disabling, scaling) is a **stopgap, not a fix**. It is done by the human through the team's incident process, or by you only with explicit approval, and you label it as a stopgap. It does not count as a fix attempt. A general "go ahead and restart or SSH in" does not override judgment: do it only if the evidence says it would help, and say why. In shared or production environments, investigation is **read-only**: read logs, run queries that do not change data, read configuration, and reproduce locally with a copy of the production configuration. Do not change data, restart services or add instrumentation there without explicit approval. If only production shows the bug and you cannot add logging, work from the logs that exist and say what extra logging would settle it.

## 2. Phase 1: investigate

Complete this before any fix.

1. **Read the error in full.** Whole message, whole stack trace, line numbers, codes. The answer is often in it.
2. **Reproduce it reliably.** Exact steps, every time or not. If it is intermittent, loop it or run it concurrently (a stress test with many threads or repeated runs) and capture the state on failure. If you cannot reproduce it, gather more data (logs, inputs, environment); do not guess.
3. **Check what changed.** Recent commits and diffs, dependency and configuration changes, deployments, environment differences. Without version control, compare file timestamps and any release notes or deployment records.
4. **Instrument the boundaries** when the system has several parts (controller, service, database; frontend, API, backend; build, CI, deploy). At each boundary record what goes in, what comes out, and what state and configuration it sees. Run once, read the evidence, and find the boundary where reality stops matching expectation. Then investigate that part.
5. **Trace backward from the symptom.** What code caused the error directly? What called it, with what value? Keep going up until you find where the bad value or state originates, and fix there. When you cannot trace by reading, log the value and a stack trace just before the failing operation and run it. In tests, print to stderr, because a logger may be suppressed. To find which test pollutes state, run tests one at a time or bisect them.

Stack-specific places to look are in the references: `references/spring-hibernate.md`, `references/aws-cloudwatch.md`, `references/react.md`, `references/build-ci-git.md`, and `references/config-and-concurrency.md` (missing or misnamed configuration, shared mutable state, races, wrong data under load). Read every one that matches the problem; if none does, continue with the general steps.

## 3. Phase 2: compare

Find similar working code in the same codebase. If you are following a pattern or reference, read it completely. List every difference between working and broken, however small. Note what the broken code depends on: configuration, environment, ordering, assumptions.

## 4. Phase 3: hypothesize and test

1. State one hypothesis in writing: "I think X is the cause because Y." Be specific.
2. Test it with the smallest possible change, one variable at a time. Prefer a check that cannot change behavior (a log, a query, a debugger) over an edit.
3. Did it confirm? Go to Phase 4. Did not? Form a new hypothesis. Do not stack fixes on a failed guess.
4. When you do not know, say "I don't understand X" and research or ask. Never pretend to know.

## 5. Phase 4: fix

1. **Write a failing test that reproduces the bug** (the simplest one; a one-off script if the project has no framework). Follow the test-first development skill if it is available; if not, the rule is the same: see the test fail for the right reason before changing code. If the cause is found but cannot yet be reproduced in a test (a rare race), say so and describe how it will be verified.
2. **Make one fix** for the root cause. No "while I'm here" changes, no bundled refactoring. When the code and its environment disagree (code reads one name, production sets another), change the side that matches the source of truth, and ask if that is unclear. Correcting a test that encodes the same wrong assumption is part of the fix, not bundling. A different defect you notice along the way is reported as a follow-up, not fixed.
3. **Verify.** The new test passes, the wider tests pass, and the original symptom is gone (run the original repro). Do not claim success without running them.
4. **Consider defense in depth.** If the bad value could enter again by another route, propose validation at the other layers where the data passes (entry, business logic, environment guard, diagnostic logging). Propose it only; add it when the user asks or the plan calls for it.
5. If it **does not work**, stop. Count the fixes tried: a fix that only partly helped or that created a new problem counts, and each reverted or stacked attempt counts once; a stopgap does not. Fewer than three: return to Phase 1 with what you learned. Three: go to section 6.

## 6. Three failed fixes: stop and report

Three failed fixes usually mean the design or an assumption is wrong, not that hypothesis four will work. Stop fixing. Write a short report with: what the symptom is, each fix tried and what happened, the pattern (each fix revealing a new coupling elsewhere, fixes needing large refactoring, each fix creating new symptoms), why the design or assumptions may be wrong, and two or three options with costs. Then wait for the human. When nobody is there, restore the code to where it was before the failed fixes (using version control, or your backups; if the code is only described, say that nothing was changed), keep a regression test only if one exists and fails for the right reason (marked clearly), deliver the report, and do not try a fourth fix. You may continue read-only investigation (for example, proposing the logging that would confirm the leading hypothesis), but change nothing. A deadline does not change this; offer a labeled stopgap as one of the options.

## 7. "No root cause found"

If a thorough investigation shows the cause is environmental, timing-dependent or external, say so, document what you checked, add appropriate handling (retry, timeout, clearer error) and add logging to catch it next time. Most "no root cause" cases are an incomplete investigation, so be sure.

## 8. Leave the record

In your final message, and in the commit or pull request description, use these headings in this order: **Symptom**, **Root cause** (and whether it is *confirmed* or *probable, unconfirmed*, with what would confirm it), **Evidence**, **Fix**, **Regression test**, **Ruled out**, **Follow-ups** (other defects found, defense in depth you propose). If the outcome is a stop or an evidence-only finding, say so in the first line, leave *Fix* and *Regression test* as "none" with the reason, and add the next steps. Write a ticket comment if asked. Do not leave debugging files or temporary logging in the repository: remove your instrumentation, and check the diff for it.

## 9. Red flags: stop and return to Phase 1

- "Quick fix now, investigate later."
- "Just try changing X and see."
- Several changes at once before running anything.
- Skipping the test "I'll check by hand".
- "It's probably X, I'll fix that."
- A fix proposed before you traced where the value came from.
- "One more attempt" after two failures.
- Each fix exposes a new problem somewhere else.

| Excuse | Reality |
|---|---|
| "It's simple" | Simple bugs have root causes too, and the process is quick for them. |
| "Emergency, no time" | Guessing is slower than finding the cause. |
| "Try this first, then investigate" | The first fix sets the pattern. Start right. |
| "I'll test after I confirm it works" | Untested fixes do not stick. |
| "Several fixes at once saves time" | You cannot tell which worked, and you create new bugs. |
| "I can see the problem" | Seeing a symptom is not understanding the cause. |
