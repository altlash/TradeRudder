# Reviewer report: verification, review and setup skills (condensed; model output)

Provenance caveat: the reviewer read CONTRIBUTING/NOTICE itself but had delegated subagents read the 15 notes and did not re-read them. Treat quotes and block counts as second-hand; spot-check before copying anything.
Common caveat: no skill was ever run on a Java/Gradle project; tests were same-family subagent runs on tiny invented repos. Nothing stable.

| Skill | Maturity | Verdict | Key caveats |
|---|---|---|---|
| Definition of Done Verifier | incubating | ready; best unattended behavior | Write real docs/definition-of-done.md first; MIT (obra) NOTICE; Gradle commands untested |
| Code Review | incubating | ready, attended first | Independent dispatch path never exercised; dirty tree makes it ask about committing (could stall unattended); MIT NOTICE; Java/Spring, React, tests/Cucumber checklists |
| Systematic Debugging | incubating | ready, low risk | Never used on Java/React; MIT NOTICE |
| Library Docs Lookup | incubating | ready, low risk | Java/Gradle lookups untested; writes docs/lookups/ (commit or not: open); MIT (idea only) |
| Project Setup | incubating | NOT ready as the kickoff's test-setup source | See below |
| Design Review | idea | ready, low risk | No money/ledger overlay; AWS overlay irrelevant now |
| Lightweight Threat Model | idea | ready | Ratings are model judgment; human should review; fits auth/guardrails/broker credentials |
| Migration Safety | idea | ready once first Flyway migration exists | Reviews migrations; does not set up Flyway; Postgres rules checked only on PGlite |
| Test Gap Analysis | idea | advisory, later | Needs JaCoCo/PIT configured; defers to DoD Verifier |
| Browser Verification | idea | attended trial after Playwright set up; not overnight | Can leave a dev server running; Apache-2.0 upstream copyright not confirmed |
| Frontend Design | idea | once UI work starts | Apache-2.0 upstream copyright "none named"; UI would be greenfield |
| PR Description | idea | later, once GitHub remote exists | Untested against real gh; overlaps ship-local |
| Dependency and CVE Triage | idea | later (needs lockfile + scanner) | Gradle path unproven; Apache-2.0 upstream copyright "none named" |
| Convention Extractor | idea | later (after a few phases of code) | Useless at kickoff |
| Behavioral Guardrails | idea | HOLD | NOTICE has a placeholder copyright line; open license item in NOTICE.md; repo may go public; largely duplicates CLAUDE.md |

## Project Setup skill vs this stack
Covered: Cucumber on JUnit Platform with Spring glue and Gradle property forwarding; Node/Vitest/jsdom/Testing Library.
Partly: Java+Gradle+JUnit 5 (single module only); Testcontainers Postgres (prose only, no verified coordinates; Testcontainers 2 renamed artifacts); fake broker (WireMock/Clock/Awaitility only; no in-process fake pattern).
Not covered: Gradle multi-module layout, Vite, Playwright, coverage/mutation/ArchUnit/CI, OpenAPI contract tests.
Its Java snippets were never compiled. It is a skill that interviews and edits a repo, not a reference. Conclusion: kickoff will do the test scaffolding itself from official docs and looked-up versions (versions.md); Project Setup can be installed as a plan-first helper later, and its Cucumber/Spring and Vitest references can be a source to check against.

## Gaps no listed note covers
Gradle multi-module test layout; verified Postgres Testcontainers setup; fake-broker pattern; architecture/guardrail-bypass tests (ArchUnit deferred by person); Playwright/Vite setup; coverage/mutation/CI; OpenAPI drift checks; brokerage-safety check that no real broker is called from tests; Gradle dependency locking; Flyway setup.

## Licensing items to carry into the plan
MIT notices (obra/superpowers, mattpocock, OthmanAdi) ship with their skills; Apache-2.0 notices for Browser Verification, Frontend Design, Dependency and CVE Triage (copyright line unconfirmed); Behavioral Guardrails has an unresolved placeholder. Record in .claude/THIRD_PARTY_NOTICES.md.
