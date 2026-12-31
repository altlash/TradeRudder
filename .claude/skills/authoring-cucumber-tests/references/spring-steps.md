# Spring glue for API-boundary steps

Use this when the repository has `cucumber-spring` or you were asked to add Spring steps. Follow the project's existing glue first.

- One class annotated `@CucumberContextConfiguration` and `@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)` in the glue package. Only one such class may exist.
- Step classes are plain classes in the glue package; inject the `TestRestTemplate`, `WebTestClient` or the project's HTTP client, `@LocalServerPort`, and repositories for assertions.
- Per-scenario state (last response, created ids) lives in a bean annotated `@Component` and `@ScenarioScope` (`io.cucumber.spring.ScenarioScope`), not in static fields.
- Database: Testcontainers with `@ServiceConnection` or `@DynamicPropertySource`, or the in-memory database the project uses. Reset data in `@Before` (truncate or delete by scenario-owned ids). Do not rely on `@Transactional` rollback: the server handles requests on other threads.
- External services: fake with WireMock (random port, stubs set per scenario, reset in `@After`), and point the application at it through properties.
- Time: inject a `Clock` bean and replace it in tests when a scenario depends on the date.
- Authentication: obtain a token or use the project's test-auth helper in a Given step; never hard-code production credentials.
- Assert on responses (status, body fields) and on stored state through repositories or read endpoints; a step that only checks the status code is usually too weak.

Keep step bodies short: parse arguments, call a helper or client, store the result. Put request building and assertions in helper classes so steps read the same way across domains.
