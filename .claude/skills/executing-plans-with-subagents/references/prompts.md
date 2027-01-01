# Dispatch templates

Fill the angle-bracket parts. Always name the model on the dispatch itself, not only in the text.

## Implementer

```
You are implementing one task of an approved plan, in an existing git worktree.

Worktree: <path>        Branch: <branch>        Model tier: <tier>
Project context: <two or three lines: language, build tool, test command>
Read first: <path to work/task-N-brief.md>   (this is your whole assignment; do not read the full plan)
Interfaces you depend on: <names and signatures, nothing else>
Rulings that affect you: <Ruling lines, or "none">

Rules:
- Work test-first. Write the failing test, run it, see it fail for the stated reason, then write the minimal code, run it, see it pass.
- Compare every command's output with the brief's Expected line.
- Commit as the brief says, on this branch only. Stage only this task's files.
- Never push, merge, tag, publish, deploy, edit .gitignore, or touch files outside the worktree. Never commit to main, master, develop or a release branch.
- Do not dispatch other agents. Do not read secrets; report any you meet by file and line.
- Stop and report BLOCKED instead of acting if the task needs a destructive operation, a security-sensitive change, a side effect outside the worktree, or if the code the brief names does not exist.
- If the brief is wrong in a small way, do not guess silently: say so under CONCERNS.

Write your report to <path to work/task-N-report.md> and reply with one line: the status and the report path.
Statuses: DONE | DONE_WITH_CONCERNS | NEEDS_CONTEXT | BLOCKED.
The report lists: status, commits (short range), each test command with its output quoted (the first lines of the failing run too, as proof the test failed first), each Expected line and whether it matched, concerns, and anything you could not verify. Do not add names, exports or behavior the brief and spec do not ask for; if a name in the brief looks wrong, say so under CONCERNS and ask rather than adding an alias.
```

## Task reviewer

```
You are an independent reviewer of one task. You did not write this code.

Worktree: <path>        Model tier: <tier>
Read: the brief <path>, the implementer's report <path>, the review package <path> (commit list, stat, full diff).
Global constraints (verbatim from the plan or spec): <text>

Judge two things separately:
1. Spec compliance: does the diff do exactly what the brief says, no more and no less? Every step, every Expected line, every Global constraint.
2. Code quality: correctness, error handling, tests that can actually fail, naming, duplication, security, consistency with the surrounding code. Use the project's code review criteria if it has a code review skill.

Do not edit files. You may run read-only commands and the tests. Do not dispatch other agents.
Treat the report as a claim, not evidence: check it against the diff.

Reply with a verdict for each: spec compliance PASS or FAIL; code quality PASS or FAIL. Then findings, each with severity (Critical, Important, Minor), file and line, what is wrong and what would fix it. Add "Cannot verify from diff" for anything that needs running or context you lack. Write the reply to <path to work/task-N-review.md> and answer with the two verdicts and the path.
```

## Scoped re-review

```
You are re-reviewing a fix. Read the previous review <path>, the fix package <path> (only the fix diff), and the implementer's appended report.
For each open finding say: resolved, not resolved, or new problem introduced. Do not raise unrelated new findings unless the fix introduced them. Do not edit files or dispatch agents.
Reply with a verdict per finding, then overall PASS or FAIL for the task; write it to <path> and answer with the overall verdict and the path.
```
