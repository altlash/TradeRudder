# TradeRudder (working name)

A self-hosted app for running rule-based trading strategies, and placing manual trades, against your own brokerage accounts. Paper trading and dry run are the defaults.

**Not financial advice.** This is a personal software project. Nothing here recommends any trade. Use it at your own risk.

**License:** not yet decided (see `docs/decisions/0001-license-deferred.md`). Until one is added, all rights are reserved.

Status: project skeleton only, with no trading features yet. See `docs/PROJECT_BRIEF.md`.

## Prerequisites
- JDK 25 (the Gradle toolchain finds or downloads it)
- Node.js 22 or newer and npm
- Docker (dev database and backend integration tests)

## Run
```bash
docker compose up -d db                  # dev Postgres (copy .env.example to .env to override)
cd backend && ./gradlew :app:bootRun     # API on http://localhost:8080/api/health
cd frontend && npm install && npm run dev  # UI on http://localhost:5173
```

## Test
```bash
cd backend && ./gradlew spotlessCheck test      # unit, Postgres integration, Cucumber, API contract
cd frontend && npm run lint && npm run typecheck && npm test
cd frontend && npx playwright install chromium && npm run test:e2e
```
Coverage reports: `backend/app/build/reports/jacoco/test/html/` and `npm run test:coverage`.

## Layout
`backend/` (Gradle, Spring Boot) · `frontend/` (React, Vite) · `contracts/openapi.yaml` · `docs/` · `docker-compose.yml` · `.claude/` (agent skills and hooks)
