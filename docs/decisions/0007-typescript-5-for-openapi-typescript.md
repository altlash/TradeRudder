# 0007: TypeScript 5.9.3 in the frontend

Status: Accepted (revisit when openapi-typescript changes)

## Context
The kickoff looked up TypeScript 7.1.2 as the latest. `openapi-typescript` 7.13.0 (latest) declares a peer dependency of TypeScript `^5.x`, so npm refused 7.1.2. It also prints a deprecation notice: the package is in maintenance mode.

## Decision
Use TypeScript 5.9.3 (exact pin). Do not bypass the peer check.

## Consequences
- The frontend is on an older TypeScript major than the latest.
- Evaluate a replacement for `openapi-typescript`, then move TypeScript forward.
