# Definition of done

A change is done when all of these hold:

1. All backend tests pass (`cd backend && ./gradlew spotlessCheck test`), including the API contract test.
2. All frontend checks pass (`cd frontend && npm run lint && npm run typecheck && npm test`), and `npm run test:e2e` when the change touches the UI.
3. New behavior has a test or Cucumber scenario that was written first and seen to fail.
4. No `float` or `double` is used for money, prices or quantities.
5. No secrets, account numbers, balances or personal paths were added.
6. Changes to orders, the ledger, guardrails or authentication had a plan first.
7. UI work was looked at running (`npm run dev`), not only tested.
8. If the API changed, `contracts/openapi.yaml` was updated first and `npm run api:generate` re-run.

Coverage is reported (JaCoCo, Vitest) but has no threshold.
