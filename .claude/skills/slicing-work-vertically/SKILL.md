---
name: slicing-work-vertically
description: "Splits an approved spec, design or feature request into thin vertical slices, each an independently deliverable and testable end-to-end increment sized for a junior developer, with acceptance criteria, dependencies and risks, starting with a walking skeleton. Drafts the breakdown as Markdown first, then publishes it to the team's tracker (Jira, GitHub Issues or another) only after explicit approval. Use when a spec, design, epic or large story must become several tickets, when planning a sprint, when handing work to junior developers, or when the user says slice, split this story, break this into tickets, create tickets or walking skeleton. Not for turning one ticket into step-by-step coding tasks (use writing-implementation-plans)."
metadata:
  version: "1.5"
---

# Slicing work vertically

Turn an approved spec into an ordered set of thin vertical slices that a junior developer can pick up, finish and get reviewed without guessing. Draft first; publish only on explicit approval.

## 1. Gather inputs

- **The spec or design**: a file path, pasted text, or a ticket key.
- **Acceptance scenarios.** Reuse any that exist. Where none exist, draft them and label them **proposed**. Label each scenario individually: one that only partitions an existing scenario keeps the "existing" label; anything new is proposed. Proposed scenarios must be confirmed before publishing.
- **Who will implement**: assume a junior developer unless told otherwise.
- **Repository layout**: one repo or several, and which layers live where. Read the repos to confirm. If you cannot access them, say so and mark every code-location detail `TBD (verify)`.
- **Size guideline**: a slice should be small enough that a junior developer could build, test and get it reviewed in about two working days. This is a slicing check, not an estimate; use the team's own guideline if it has one. **Never give estimates** (story points, T-shirt sizes, hours or days) for any slice or ticket: the team estimates with its own sizing method.
- **The tracker** (Jira, GitHub Issues, another tool, or none): needed only at publishing time, unless it changes the draft format. Look for hints first (project instructions, existing issues, the git remote host); ask then.

**Is it ready to slice?** It is if you can name, without inventing, who does what and what they will see, for at least the walking skeleton. A stated user and goal with no concrete behavior, decision or measure (for example "improve reporting") is not ready. **This gate wins over the assumptions rule below: assumption-based drafts are only for requests that are ready.** For a request that is not ready, in any kind of session, reply briefly (about ten lines) and stop, with no slices:

1. One line on why it cannot be sliced yet.
2. The one question that would unblock it (fold closely related parts into it; do not ask a list).
3. The scope assumptions you would use for everything else.
4. An offer to clarify requirements or run a discovery spike first (an offer, not a slice block).

Use a requirements-clarification skill if one is available; otherwise ask: who is the user, what can they not do or see today, what would done look like (a behavior or a measure), and what is the smallest useful version.

**Missing details when it is ready.** Ask the single most blocking question first, and list non-blocking gaps together with the default you will assume. If the user cannot answer, says to proceed, or the session is unattended, start the draft with a line saying it is an **assumption-based draft**, list the assumptions, and continue.

## 2. Slicing rules

1. **Vertical, by behavior.** Each slice delivers something a user or downstream system can observe, cutting through every layer it needs. Never slice by layer ("the database part", "all the endpoints"). A slice with no UI is fine when its result is observable another way (an API response, stored data, a log entry, a metric); say how to verify it. A pure enabler slice is allowed only when justified, labelled `enabler`, and kept rare.
2. **The walking skeleton comes first among feature slices**: the thinnest working end-to-end path linking the main components, deployable but usually behind a flag. If it depends on unanswered technical questions, run a `spike` before it or in parallel. A spike is the one slice that may precede the skeleton.
3. **Choose a splitting pattern that fits**, then the split with the most equal-sized slices that lets low-value slices be deprioritized. Patterns: workflow steps, operations (create, read, update, delete), business-rule variations, variations in data, data-entry methods, major effort first, simple before complex, defer performance, break out a spike.
4. **Check every slice against INVEST**: independent (ordering dependencies stated), negotiable, valuable, estimable (by the team; you do not estimate), small (fits the size guideline), testable. Merge or split until each passes. If a non-spike title needs "and", test whether it is really two behaviors.
5. **Unknowns become spikes**: time-boxed (default half a day to a day), with the questions to answer and the decision each feeds. Combine related questions into one spike (at most about five questions) and keep the number of spikes small. If the answers could re-shape later slices, say which. When repository access is missing, make one early spike ("locate the code to start from and imitate") whose findings fill in `Start here` for later slices.
6. **Hard requirements are not deferred.** A numeric target (for example "100,000 records must not time out") needs a measurable criterion on a slice, with how it is measured: data size, environment, pass threshold. Security and privacy criteria (hashing secrets, rate limiting, not leaking whether an account exists, authorization) belong in the slice that introduces the exposure, or earlier. If they would push the skeleton past the size guideline, keep the skeleton thin and put them in the next slice, but only when the flag cannot be enabled before that slice ships. Softer needs (accessibility, observability) go into the criteria of the slice that needs them.
7. **Several repositories: one ticket per repo.** A slice that needs changes in more than one repo is split into a separate ticket for each repo, with ids like S3a (backend) and S3b (frontend), linked to each other. Each ticket is independently mergeable and shippable: the contract or backend part comes first and must be backward compatible, and the consumer part follows. State the slice's end-to-end behavior once, as the criteria of the ticket that completes it, and reference it from the other. Each repo's ticket also carries its own criteria (for example contract tests). If the repos share a feature flag, say which ticket introduces it. In a single-repo project this rule does not apply; group tasks by layer instead.
8. **Every slice is shippable.** It can be released on its own, behind a feature flag if it would otherwise be visible but incomplete. Slices of one feature normally share one flag. The skeleton introduces it (or a small `enabler` does, if the codebase has no flag mechanism), and it covers backend endpoints as well as the UI. Keep it off in production until every slice needed for a safe, complete experience is done (an early slice can expose a dead-end link or leak information), and add a final `rollout` item to turn it on and later remove it. Rollout items are exempt from the rule that enablers are rare.
9. **Ready for a junior developer.** Give a `Start here` pointer and an example to imitate, but only after finding them in the repo; otherwise `TBD (verify)`. Never invent file paths, class names or endpoints. Locations the user stated (such as "backend in /api") are inputs: use them, labelled "per request, unverified". For `at risk` slices, suggest pairing or a named reviewer.

## 3. Process

1. Restate the goal in three to five lines, with assumptions and open questions. Combine this with any blocking question in one reply. If the user cannot respond, continue on your stated assumptions.
2. Identify the walking skeleton and any spike needed before it.
3. List the behaviors and variations the spec requires, apply splitting patterns, and draft slices.
4. Check each slice against the rules. Merge or split.
5. Order the slices: spike and skeleton first, then the riskiest and most valuable. Mark which can run in parallel.
6. Present the draft and revise on feedback. Do not touch the tracker.
7. When the user approves, publish (section 5).

## 4. Draft format

The summary table is the single source for these attributes: id, title, type (`skeleton`, `feature`, `enabler`, `spike`, `rollout`), depends on, parallel with, repo (multi-repo only), flag, and size status. Size status is `fits`, `at risk`, `needs split`, or `unverified`, judged against the size guideline; it is a slicing check, not an estimate. `unverified` means the size is unknown (you cannot inspect the code), not that the slice passes; say who re-checks it and when (usually right after the spike). A time-boxed spike is `fits` by definition.

Then one block per slice, without repeating table columns:

```
### S<n> (<type>): <verb phrase describing the observable outcome>
- **Outcome:** one sentence a stakeholder could verify
- **Acceptance criteria:** Given/When/Then scenarios, marked "proposed" where you wrote them (a plain checklist if the team does not use BDD). Spikes list the questions to answer and the decision they feed.
- **How to verify:** how anyone can see it works
- **Tasks:** grouped by repository or layer, in order
- **Start here:** verified location and example to imitate, or TBD (verify)
- **Risks and unknowns:** what could make this bigger or block it
- **Sizing check:** one line on why it fits the size guideline or does not. No estimates.
- **Done when:** the team's definition of done, plus any exceptions
```

Spike blocks give the time-box, the questions with the decision each feeds, and how to verify the answers, instead of Tasks and Done when. For a multi-repo slice, give each repo's ticket its own block (S3a, S3b). End with open questions and assumptions. Keep secrets and personal data out of every output. If the work handles data about individuals (for example performance or HR data), list privacy and fairness as a risk, such as individual versus aggregate views.

## 5. Publish to the tracker (only after explicit approval)

- Proposed acceptance scenarios must be confirmed first.
- Show the exact list of items to create (titles, types, parents, links, labels), confirm the target project or repository, and get a clear yes.
- Search for existing issues that already cover a slice, to avoid duplicates.
- Create in dependency order so links can use the keys just created. Report every key or URL and any failure. Do not retry blindly; check what already exists first.
- Do not set assignees, sprints or milestones unless asked. Use only labels and issue types that already exist.
- Mind where the text will be visible. Do not put client-confidential details in a public repository or a tracker the client does not own.
- **Jira:** use the available Jira tools. Look up the project's issue types and required fields first. Create each ticket (a slice, or one repo's part of a slice) as a story or the project's equivalent, with acceptance criteria in the description or in the project's criteria field if it has one. Create per-layer tasks as subtasks, spikes as the project's spike type or a task labelled `spike`, dependencies and the links between a slice's per-repo tickets as issue links, and the flag rollout item as a task linked to the last slice.
- **GitHub Issues:** use `gh issue create`. Create each ticket as an issue, in its own repository for per-repo parts, and per-layer tasks as sub-issues. Link a slice's per-repo issues and other dependencies with parent and blocked-by relationships; recent versions of the `gh` CLI support these, and on older versions fall back to a task list or references in the description.
- **Another tool, or none:** save the draft as a Markdown file, say where it is, and keep it pasteable.

## 6. Red flags

Stop and fix if any appear: a slice named after a layer; a slice over the size guideline; any estimate (points, T-shirt sizes, hours, days); a ticket that spans two repositories; a slice without acceptance criteria or a way to verify it; a spike hidden inside a feature; a non-spike title that needs "and"; a strictly linear chain of dependencies with no parallel work (say so); invented file paths; a numeric requirement with no measurable criterion; a flag enabled before the experience is safe; publishing before approval.
