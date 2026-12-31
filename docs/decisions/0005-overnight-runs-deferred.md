# 0005: Overnight launcher deferred

Status: Accepted

## Context
The owner expects unattended runs. The overnight hook libraries are installed, but the hooks that depend on a launcher are left inert.

## Decision
The overnight launcher and its hooks are not enabled. The SubagentStop test gate is not registered.

## Consequences
Decide on a launcher (and review the inert hooks' behavior) before the first unattended overnight run.
