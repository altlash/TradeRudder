# 0002: CI, Dockerfile, Terraform/AWS, ArchUnit and coverage thresholds deferred

Status: Accepted

## Context
The skeleton targets local development only. The owner chose to add these later, once the project is more mature.

## Decision
Not in the skeleton:
- GitHub Actions CI (add after the skeleton, when more mature).
- Backend Dockerfile (comes with Terraform/AWS).
- Terraform and AWS hosting (`infra/` is created then; no cloud resources are created at kickoff).
- ArchUnit architecture tests (the owner wants to learn more first). The CLAUDE.md rules are enforced by review until then.
- Coverage thresholds. JaCoCo and Vitest coverage are report-only; the owner does not want enforced percentages.

## Consequences
Each item needs its own decision record when taken up. Until CI exists, the Stop test gates and the definition of done are the only automatic checks.
