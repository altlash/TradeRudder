# Interview

## Taken from documents (offered for correction)
Personal self-hosted trading app; Java/Spring Boot/Gradle, PostgreSQL, React+TS; Alpaca paper via adapter, fake broker for tests; JUnit 5, Cucumber, Testcontainers; out of scope per brief (hosted/multi-user, AI picking, options, margin, shorts, intraday, mobile).

## Batch 1 (partial)
- License: wants a license that bars commercial use by others but allows personal use. Replaces the brief's "MIT or AGPL" open question (neither restricts commercial use). Recommendation pending: PolyForm Noncommercial 1.0.0 (source-available, not OSI open source). Exact text to be looked up, not recalled. Not legal advice.
- License (updated): prefers a license from GitHub's license picker; does not need one now. Decision: no LICENSE file in the skeleton; license stays open in docs/decisions/. Note: GitHub's picker has no noncommercial option, so the earlier no-commercial-use wish and this preference conflict; revisit before going public.
- Ownership: personal assumed (not yet confirmed).

## Still open
- Where it runs and ships (local/Compose, CI, Dockerfile)
- Test levels and definition of done
- Unattended autonomy and guard hooks

## Batch 1 answers: running and shipping
- Local only for now. Postgres is already decided (CLAUDE.md), so a Docker Compose file for dev Postgres is in (dev-only placeholder credentials, no real secrets).
- GitHub Actions CI: after the skeleton, when more mature. Not in the skeleton.
- Later: Terraform and AWS hosting. Not in the skeleton; no cloud resources are created at kickoff. Record as a future decision in docs/decisions/.
- Dockerfile for the backend: proposed "later, with Terraform/AWS" (awaiting confirmation).
- Dockerfile: skipped for now (confirmed); comes with Terraform/AWS.

## Batch 1 answers: testing (partial)
- Wants as much test setup as possible in the skeleton (all four levels: backend unit/integration, Cucumber, frontend unit, browser e2e).
- Repo layout (one repo vs separate backend/frontend) is to be worked out in the stack discussion. Documents already point to a single repo: CLAUDE.md says "one modular application"; the brief lists `frontend/` beside the Gradle modules. Recommendation: monorepo (awaiting confirmation).
- Still open: definition of done, coverage gate, architecture-rule tests, API contract tests.

## Batch 1 answers: testing (continued)
- Definition of done: approved as proposed: all backend and frontend tests pass; new behavior has a test/scenario written first; no float/double for money; no secrets added; orders/ledger/guardrails/auth changes had a plan first; UI work looked at running.
- Architecture tests (ArchUnit): skipped for now, person wants to learn more first. CLAUDE.md rules stay enforced by review only; revisit later.
- Coverage: report only (JaCoCo, Vitest coverage), no enforced thresholds.
- API contract tests: wanted in the skeleton.
- Repo layout: to be reviewed in depth together (monorepo is the working assumption; not decided).

## Batch 1 answers: layout and contracts
- Repo layout: Option B, one repo with top-level folders: backend/ (Gradle multi-module), frontend/ (React+TS, Vite), contracts/ (openapi.yaml), infra/ (Terraform, later, not created now), docs/, docker-compose.yml.
- Frontend runs on its own dev server (Vite, proxying to backend); not packaged into a Java artifact.
- Contracts: spec-first OpenAPI (contracts/openapi.yaml, one trivial health endpoint); backend test checks API matches spec; frontend types generated from spec, mocks validated against it. Pact not used.

## Still open
- Working style: unattended autonomy, guard hooks, planning/TDD/review skills.
- Ownership confirmation (personal assumed).

## Batch 2 answers: working style
- Ownership: personal, no employer or client (confirmed).
- Agentic development is a goal of the project: person present for much of it, plenty of unattended runs too.
- Wants as many hooks as the project needs. Usage log hook excluded (already installed at user level).
- Wants planning, test-first and review skills; wants to use all agentic components that fit. Warnings by maturity still apply in phase 4 (many are idea/incubating, unproven).

## Interview summary (sent for confirmation)
Personal self-hosted trading app; monorepo (backend/ Gradle multi-module Java+Spring Boot, frontend/ React+TS+Vite, contracts/ OpenAPI spec-first, docs/, docker-compose Postgres); local only; Terraform/AWS, CI, Dockerfile, license, ArchUnit, coverage thresholds all deferred; all four test levels plus contract tests; DoD as approved; maximal agentic components with unattended-run support.
- Interview summary confirmed by the person (2026-12-30). Person will review each component's maturity as the project progresses; most are non-stable because this is their first real-project trial.
