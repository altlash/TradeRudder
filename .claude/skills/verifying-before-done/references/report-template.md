# Verification report template

Short, with no repetition between sections. One row per thing that must be true. Results: Verified, Partial, Failed, Not verified. Evidence is a command and its result, or a file and what was read.

````markdown
# Verification: <ticket or change, a few words>

Date: <YYYY-MM-DD>   Base: <branch or commit | no base>   Head: <commit, and whether the tree has uncommitted changes | no commits>
Definition of done: <path of docs/definition-of-done.md | default, no project file>   Criteria from: <ticket, user, plan | not provided>
Last code change: <time or commit>   All commands below ran after it: <yes | no, which did not>

## Verdict: <VERIFIED | NOT DONE>
<One to three lines.> Gaps: <numbered list of Failed and Not verified rows, each with what would close it>

## Acceptance criteria
| Id | Criterion | Evidence (test or manual check) | Result |
|---|---|---|---|
| C1 | <...> | <test or scenario, file; ran now: command, result> | Verified / Verified (weak: why) / Partial / Failed / Not verified |

## Definition of done
| Id | Item | Evidence | Result |
|---|---|---|---|
| D1 | Tests pass | `<command>` exit <n>; <run>, <failed>, <skipped> | Verified |
| D2 | Lint and format clean | `<command>` exit <n>; <errors> | Verified |
| D3 | Build succeeds | `<command>` exit <n> | Verified |
| D4 | Tests added for changed behavior | [seen: <files in diff>] | Verified |

## Observations
<files outside the stated scope, flaky results, partial runs, skipped tests, cached results>

## Not run, and why
<commands not allowed or not runnable here>
````
