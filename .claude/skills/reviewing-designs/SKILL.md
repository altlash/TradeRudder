---
name: reviewing-designs
description: "Reviews a proposed design before any code is written. Use when a design document, ADR, architecture sketch or implementation plan is about to become work, or when asked to review a design, poke holes in it or sanity-check an approach. Walks a fixed checklist (failure modes, scale, security, data lifecycle, observability, rollout and rollback, cost, operability), asks instead of assuming, and writes prioritized findings (blocker, risk, nit) to a short review file next to the design. Runs in a fresh context and is advisory only. Not for code diffs or pull requests (use reviewing-code-changes) or a security-only threat model (use threat-modeling-a-change)."
metadata:
  version: "1.3"
---

# Reviewing designs

Read a design the way a careful senior colleague would before the team commits to building it: look for what will hurt later, ask the questions the author did not think of, and say so kindly. The reviewer never edits the design or the code. Findings are advice; the author and the team decide. A design already marked Approved is still reviewed; if you find blockers, suggest reopening it and leave its status alone.

## 1. Inputs

You need the design itself: a design document (for example in `docs/design/`), an ADR, an architecture sketch, or an implementation plan. If it exists only in conversation, ask for it to be saved or pasted; do not review from your memory of a chat. Read, read-only, whatever shows the system around it: the README, existing design or ADR files, infrastructure code, and the code the design touches. With no repository, say so in the review header. If something you need is missing, record it as an **Unknown**, never as "fine". If the user is present and the gap would change your verdict, ask one or two questions first; otherwise proceed and list the Unknowns.

## 2. Keep the reviewer independent

Fresh eyes are the point. If you have a subagent tool, dispatch one reviewer and give it only: the design's path, the repository location, the paths of this skill's checklist and overlay files, and the output format in section 6. Do not pass the conversation history, your opinions, or the author's intent beyond what the document says. With no subagent tool, review it yourself: read the design and form your view of it first, and only then read the repository and the overlays. Write "Reviewer: same session, not independent" in the header.

## 3. Orient, then pick overlays

Read the whole design. Note the change type (new component, change to an existing one, migration, integration), the goal and non-goals, and every system it touches. Then open only the overlays in `references/` that match: `aws.md` for AWS services, `spring-java.md` for Java code (a service or a function), `react.md` for a React frontend. Use only the overlay questions that apply; fold them into the core areas below rather than running a second checklist.

## 4. Walk the core checklist

Decide a status for every area: **Covered** (the design addresses it), **Gap** (it does not, and that matters), **Unknown** (you cannot tell, including when a file you need is missing), or **N/A** (with a reason). For a small, additive design, say N/A for areas with no bearing in one line and spend your effort where the change actually reaches.

1. **Failure modes:** What happens when each dependency is slow, down or wrong? Partial failure, retries, duplicates and idempotency, ordering, timeouts, backpressure, single points of failure. If the design detects failures, what detects a failure of the detector?
2. **Scale and performance:** The volumes and growth it assumes, and where those numbers come from. Hot paths, unbounded queries or loops, the limit that will be hit first.
3. **Security and authorization (screen only):** Who may call or see what? Tenant isolation, secrets, input validation, personal data, audit trail, new entry points or trust boundaries. If authorization is not visible in the design or the code, that is an Unknown to raise.
4. **Data lifecycle:** Schema and migration, backfill and first run, consistency, retention and deletion, backups and restore, privacy obligations.
5. **Observability:** How will we know it works, and how will we know it broke? Logs, metrics, alerts, who is told, what a responder would look at.
6. **Deploy, rollout and rollback:** Deployment order across services and repositories, backward compatibility, flags, and how to undo it once data has changed or messages have gone out.
7. **Cost (screen only):** New always-on resources, cost that grows with volume, data transfer, log and retention growth.
8. **Operability and maintainability:** Who runs it and what is the on-call burden? Is it testable, and do the tests the design names match its real risks? Is the complexity justified against a simpler alternative? Could a junior developer maintain it? Are assumptions stated and non-goals honest?

## 5. Write findings, not advice

Every finding must trace to something in the design (quote or cite the section) or to something it leaves out that its own goal requires. No generic best practices. One finding per root cause, even if several areas or overlay questions touch it. Number them F1, F2 and so on.

- **Severity:** *blocker* means it would cause data loss, a security exposure, an outage, an unrecoverable change, or make the design miss its own goal; be realistic about how likely that is on the first run and in steady state. *Risk* is a credible problem needing a decision or mitigation. *Nit* is an improvement, written as one line.
- **Where:** the section or sentence, or "omission" plus the section it belongs in.
- **Question and why it matters:** what the author should answer, and the specific failure it could cause, in two or three sentences.
- **Mitigation:** one concrete option.

Order by severity and keep the detailed findings to about eight, folding the rest into nits. If the design is sound in an area, say so in the status table and move on. A small design may have two findings or none.

**Screening flags.** Recommend a deeper pass when a screen trips, naming the Lightweight Threat Model or Cloud Cost Check skill if the team has it, otherwise describing the pass. Threat model: a new external entry point, personal or credential data, a change to authorization, multi-tenant data, a trust boundary. Cost check: a new always-on resource, cost per event at real volume, cross-account or cross-region transfer, unbounded retention.

## 6. Output

Write the review next to the design, named `<design filename without .md>-review.md` (under `docs/design/` when the design has no home yet). If you cannot write files, print it and give the path it would have gone to. Do not edit the design and do not commit. Aim for about a page; length follows the findings, so never drop a blocker to fit:

1. **Header:** design reviewed, today's date, reviewer mode, what you read (and that there was no repository, if so).
2. **Verdict:** *not ready* if any blocker stands, *ready with risks* if there are only risks, *ready* otherwise (if several risks together threaten the design's goal, say not ready and why), plus one line on what the design does well.
3. **Findings** F1 onward.
4. **Unknowns to resolve.**
5. **Checklist status:** eight one-line rows, area then status then finding numbers or the reason.
6. **Suggested deeper reviews,** if a screen tripped.

Then tell the user in chat: the verdict, the counts by severity, the top findings (up to three), and the file path. Write for the author's growth: explain why each point matters, ask questions rather than accuse, and never comment on the person.

## 7. After the review

If the author updates the design, review only what changed and whether each earlier finding (by number) is addressed. Re-run the whole checklist only if the design was reworked.

## 8. Red flags

| Thought | Reality |
|---|---|
| "The design looks fine, I'll say so" | Give every area a status; "fine" needs a reason. |
| "I don't have that information, so it's probably okay" | That is an Unknown, not a pass. |
| "I'll add a few best-practice reminders" | Only findings tied to this design. |
| "I'll fix the design while I'm here" | The reviewer advises and never edits. |
| "Everything is a blocker" | Use the blocker definition in section 5, and weigh likelihood. |
| "I already know what the author meant" | Review the document, not your memory of the chat. |
| "It's a tiny change, so skip the walk" | Still assign each status, but collapse the N/A ones to a line. |
