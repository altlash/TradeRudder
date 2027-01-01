# Discovery (phase 1)

Sources read: CLAUDE.md, CLAUDE.local.md (private; nothing from it copied here), docs/PROJECT_BRIEF.md, .gitignore, .claude/skills/kicking-off-projects/. No code, no git repo, no manifests, no tests.

## The idea
Self-hosted app to run rule-based trading strategies and manual trades against the owner's own brokerage accounts, with a React dashboard. Also a Java + React testbed for an agentic development toolkit.

## Already decided (CLAUDE.md)
- Java (latest LTS), Spring Boot, Gradle, one modular app; PostgreSQL; React + TypeScript
- JUnit 5, Cucumber, Testcontainers, a fake broker
- Package root `dev.altlash.trading`; product name kept out of package/module names
- Paper/dry run default; one guardrail service for all orders; BigDecimal money; injected Clock, UTC storage; broker SDKs only in adapter modules; broker is source of truth; idempotent client order ids
- Plan first for orders/ledger/guardrails/auth; failing test first; no commits unless asked; decisions go in docs/decisions/

## Proposed in brief, not decided
- Modules: domain, strategy, guardrails, execution, ledger, broker-api, broker-alpaca, marketdata, backtest, web, frontend/
- Phase 1 of the brief: domain, ledger, guardrails, fake broker (skeleton should not build these features)

## Open
- License (MIT or AGPL); market data source; own machine vs small server; scheduler when machine asleep
- Local toolchain: Java 17.0.4.1 installed [seen], but CLAUDE.md says latest LTS; Node v22.17.1, Git 2.37.1, Docker 20.10.17 [seen]
- Gradle wrapper/Spring Boot/Java versions must be looked up
- Folder is not a git repo yet; .gitignore already exists
- Sibling folder ../AgenticDevelopment exists (possible component repo; not yet confirmed by the person)

## Component repository
Not yet asked.

## Component repository (indexed in phase 2)
Path: ../AgenticDevelopment (MIT; README, NOTICE read). 110 notes: 1 candidate, 29 incubating, 80 idea, 0 stable, 0 retired. No evaluation notes exist yet, so almost everything is unproven.
Likely relevant to Java/Spring/Gradle/React/PostgreSQL/Cucumber: Test-Driven Development, Cucumber BDD, Requirements to Scenarios, Code Review, Definition of Done Verifier, Implementation Plan, Design Brainstorm, Spike and Decision Record, Library Docs Lookup, Migration Safety (generic), Lightweight Threat Model, Component Usage Log hook, Destructive Command Guard hook, Secret & PII Exposure Guard hook, Java hooks (Format, Test Gate, Test on Edit, Protected File Guard, Session Start, Dependency Vulnerability Scan), Project Setup skill.
Notes still to be read in full in phase 4 before any are recommended.
