# Tests and Cucumber checklist

- **Does the test prove the behavior?** Each assertion could be false; no assertion-free steps, no `assertTrue(true)`, status-code-only checks where a body or stored state matters, no loosened expectations to make a test pass.
- **Was it seen to fail?** New tests that pass without any production change deserve a question.
- **Isolation and flakiness:** `Thread.sleep` or fixed waits, shared static state, leftover data between scenarios, non-unique test data, wall-clock and time-zone dependence, fixed ports, uncontrolled external services, tests that depend on order.
- **Mocks:** real collaborators where cheap; mocks only at the edges; assertions on mock calls instead of outcomes.
- **Coverage of the change:** failure and edge cases for the new behavior, regression test for each bug fixed, tests for new branches.
- **Cucumber:** scenarios in business language, one behavior each, names that state the outcome; duplicate or near-duplicate steps; steps reused rather than added; Background small; scenarios match the approved wording; the test runs under the normal test task.
- **Skipped or disabled tests:** `@Ignore`, `@Disabled`, skipped tags and commented-out tests added in the diff.
- **Test code quality:** readable setup, helper use, no duplicated fixtures, deterministic data.
