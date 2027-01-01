# 0004: Monorepo layout and hook roots

Status: Accepted

## Context
Backend (Java) and frontend (React) could be separate repositories or one.

## Decision
One repository:
- `backend/`: Gradle Kotlin DSL multi-module build (`domain`, `app`, shared convention plugin in `buildSrc`), package `dev.altlash.trading`.
- `frontend/`: React + TypeScript on Vite with its own dev server (proxying `/api` to the backend). It is not packaged inside a Java artifact.
- `contracts/openapi.yaml`: spec-first API contract. The backend contract test validates responses against it; the frontend generates types from it.
- `docs/`, `docker-compose.yml` (dev Postgres), `.claude/`. `infra/` comes later.

Hook scripts that run builds find the project roots through `.claude/hooks/lib/project-roots.sh` (`BACKEND_DIR=backend`, `FRONTEND_DIR=frontend`).

## Consequences
One pull request can change backend, frontend and contract together. Tooling must be run from the right folder.
