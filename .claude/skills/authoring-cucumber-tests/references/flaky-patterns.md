# Flaky patterns in Cucumber suites

For each finding report: file and line, pattern, why it flakes, suggested replacement. Do not change anything until approved.

| Pattern | Why it flakes | Suggested fix |
|---|---|---|
| `Thread.sleep` or fixed waits | Too short on a slow machine, wasteful on a fast one | Poll for the condition with Awaitility (bounded timeout), or make the work synchronous in tests |
| Shared static or singleton state | Scenarios leak into each other; order matters | Scenario-scoped state: a `@Component` with `@ScenarioScope` (`io.cucumber.spring.ScenarioScope`, from `cucumber-spring`), or a fresh object in `@Before` |
| Leftover data between scenarios | A later scenario sees earlier rows | Clean in `@Before`/`@After` explicitly. `@Transactional` rollback does not cover requests handled on the server's threads |
| Non-unique test data | Collisions on unique keys, parallel runs | Generate unique values per scenario (UUID suffix), never reuse fixed ids |
| Wall-clock and time zone dependence | Fails near midnight, month ends, DST, other zones | Inject a `Clock`; fix the time in the test; use UTC |
| Fixed ports | Port already in use | `RANDOM_PORT`, and read the port from the context |
| Uncontrolled external services | Network, rate limits, changing responses | Fake them (WireMock or similar) and assert on the calls made |
| Eventual consistency asserted immediately | Async listeners, queues, caches | Await the result with a bounded poll, or run the listener synchronously in tests |
| Unordered results compared by position | Database or set ordering changes | Sort in the assertion or use order-insensitive matchers |
| Scenarios that depend on each other | Breaks under filtering, reruns, parallel | Each scenario sets up its own data |
| Large Background or heavy shared setup | Slow, hides what the scenario needs | Move setup into the scenario; keep Background to the few lines every scenario needs |
| Randomness without a seed | Different input every run | Seed it and log the seed |
| Assertions that swallow failure (try/catch, `assertTrue(true)`) | Green without testing | Remove; assert the real outcome |
| Setup steps that ignore error responses | A failed setup call shows up later as a confusing mismatch | Assert the status and that an id came back |
| Money as `double` with a tolerance | Hides rounding errors | `BigDecimal`, compared exactly |
| Tag `@ignore`/`@wip` left on forever | Hidden coverage loss | Report; ask whether to fix or delete |

Retry-on-failure plugins and rerun files hide flakiness. Report them; do not add them.
