# Threat model template

About two pages of table plus short blocks (three pages at most). Write only what can be supported. Date comes from the environment.

````markdown
# Threat model: <the change, in a few words>

Date: <YYYY-MM-DD>   Method: STRIDE on new or changed flows and boundary crossings   Budget: <aimed at one to two pages, at most ten threats>
Scope: <what is covered, and what is not>
Not reviewed: <components the design names but no input was given for>
Inputs reviewed: <design documents, files and directories read, tickets>
Limits of this review: design-level review from the inputs above. No testing, scanning or exploitation was done, code was read only where listed, and this is not a security assessment, audit or attestation. Controls not seen are reported as "no control seen".
Reviewed by: ____________________   Date: __________   (human sign-off; left blank by the author)

## Change and assets
<the change in a sentence; assets; actors and what each can already do>

## Assumptions (to confirm)
1. <assumption> (confirm with: <role>)

## Data flow and trust boundaries
Entities, processes, stores:  E1 <...>  P1 <...>  D1 <...>
Flows: F1 <from> to <to> (<protocol>, <data>) crosses B1 [new / changed / unchanged]
Boundaries: B1 <e.g. internet to API>  B2 <...>

## Threats
| Id | STRIDE | Scenario (actor, path, consequence) | Likelihood (reason) | Impact (reason) | Priority | Flow or boundary |
|---|---|---|---|---|---|---|
| T1 | E | An authenticated user of tenant A requests tenant B's orders by changing the tenant id in the path | Medium: ids are guessable | High: customer data of another tenant | Must fix | F2, B2 |

## Mitigations, tickets and tests
### T1 <short name>
Control: <specific and located>. Existing pattern to reuse: <file:line, or none seen>.
Ticket: <title>. Owner (role): <...>. <Two lines.> Acceptance: Given <...> When <...> Then <...>.
Test idea: Given <...> When <...> Then <...>.

## Existing controls seen
| Control | Where | Covers |
|---|---|---|
| <e.g. JWT validation filter> | [seen: file:line] | T2 (partly) |
Not seen or not checked: <list>

## Also considered
<extra and pre-existing findings beyond ten, one unrated line each, at most ten lines>

## Considered and dismissed
| Threat | Why dismissed |
|---|---|

## Accepted risks
Normally empty: only a named human accepts risk.

## Proposed for acceptance (owner decides)
| Threat | Why it may be acceptable | Owner (role) | Watch for |
|---|---|---|---|

## Questions for humans
- <question> (ask: <role>)
````
