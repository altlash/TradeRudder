# TradeRudder (working name)

A self-hosted app for running rule-based trading strategies, and placing manual trades, against your own brokerage accounts.

Read `docs/PROJECT_BRIEF.md` before planning or building. It holds scope, design decisions, phases and open questions.

## Stack
- Backend: Java (latest LTS), Spring Boot, Gradle, one modular application
- Database: PostgreSQL
- Frontend: React with TypeScript
- Tests: JUnit 5, Cucumber for behavior, Testcontainers, a fake broker

## Rules that always apply
- This repository may become public. Never add API keys, account numbers, real balances or positions, personal strategies, personal paths, or employer or client names.
- Paper trading and dry run are the defaults. Never enable live trading, and never call a real broker from a test.
- Every order, automated or manual, goes through the same guardrail service. Strategies cannot override it.
- Money, prices and quantities use `BigDecimal`, never `float` or `double`.
- Time comes from an injected `Clock`. Store UTC; apply market time zones explicitly.
- Broker SDKs and HTTP calls stay inside that broker's adapter module.
- The broker is the source of truth for cash and positions. The local ledger records which sleeve owns what.
- Order submission must be safe to retry (unique client order id).
- Keep the product name out of package and module names (`dev.altlash.trading`).

## Working agreement
- Plan first for anything touching orders, the ledger, guardrails or authentication.
- Write the failing test or scenario before the behavior.
- Do not commit unless asked.
- Record design decisions in `docs/decisions/`.

## Terms
- **Sleeve:** a slice of an account with its own cash, positions and results, run by one strategy. In the UI, use plain wording ("strategy allocation").

## Commands
- Backend (from `backend/`): `./gradlew spotlessCheck test` (needs Docker running for Testcontainers); `./gradlew spotlessApply` to format; `./gradlew :app:bootRun` to run (needs the dev database).
- Dev database: `docker compose up -d db`. Set `DB_PORT` (and `DB_URL`) in `.env` if port 5432 is taken.
- Frontend (from `frontend/`): `npm run dev`, `npm run lint`, `npm run typecheck`, `npm test`, `npm run test:coverage`, `npm run test:e2e`, `npm run api:generate`.
- Run the whole done-check from `docs/definition-of-done.md`.

## Layout
- `backend/` Gradle modules `domain` and `app`; `frontend/` React + TypeScript (Vite); `contracts/openapi.yaml` is the API contract (edit it first, then code); `docs/` brief, decisions, definition of done; `docs/kickoff/` records how the skeleton was built.

## Git and conventions
- Never commit on main; commit and push only non-main branches. Agents never merge pull requests.
- Conventional Commits. Version is SemVer (`backend/gradle.properties`, `frontend/package.json`).
- Fake credentials use the `changeme-...` convention, for example `changeme-dev-only`. Real secrets never go in files.
- Gradle wrapper upgrades are done by the owner, not by agents.
- Stop hooks run the test suites before a session ends. `SKIP_TEST_GATE=1` disables them for one run.
- Deferred decisions (license, CI, Dockerfile, Terraform/AWS, ArchUnit, coverage thresholds) are recorded in `docs/decisions/`.
