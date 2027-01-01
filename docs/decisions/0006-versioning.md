# 0006: Semantic versioning, starting at 0.1.0

Status: Accepted

## Context
A date-based scheme (YYYY.MM.DD.BUILD) was considered and dropped in favor of SemVer.

## Decision
SemVer, starting at 0.1.0. The version lives in `backend/gradle.properties` and `frontend/package.json`. Commits follow Conventional Commits. No changelog yet.

## Consequences
Keep the two version numbers in step when releasing.
