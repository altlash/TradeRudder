---
name: requirements-to-scenarios
description: "Interviews the requester one question at a time, each with a recommended answer, until the ambiguity in a feature request or ticket is resolved, then writes the agreed behavior as Given/When/Then scenarios labeled must-have or nice-to-have, in business language, reusing the wording of existing feature files. Settles what the system should do, not how to build it. Use when a ticket has no or vague acceptance criteria, when the expected behavior of a new feature or change is still unclear, or when someone says grill me, pin this down or write the scenarios. Comes before design: how to build it belongs to designing-before-building, and turning approved scenarios into Cucumber code to authoring-cucumber-tests. Outputs reviewable text, not code."
metadata:
  version: "1.3"
  upstream: "mattpocock/skills grilling and grill-me (MIT)"
---

# Requirements to scenarios

Interview the requester until you share one understanding of what the change must do, then write that understanding down as scenarios the team can approve and later automate. Do not design or write code in this skill.

## 1. Start

1. Read the request or ticket and any linked material.
2. **Look up facts yourself.** Before asking anything, read the repository for what it already does: existing `.feature` files (for style and step wording), related code, API docs, nearby tickets. Never ask the requester for something you could find. When a question needs a fact you cannot find, say so and ask.
3. Say in two or three lines what you understood and what you found, including gaps: concepts the ticket assumes that the repository does not have (for example no notion of cancelled orders or past orders), which may mean more work than the ticket suggests. If the ticket is too vague to act on ("make it work properly"), your first question is about the goal and who it is for. Then start the interview.

## 2. The interview: one question at a time

Map the request as a **decision tree**: each open decision leads to others that depend on it. Work it down, asking the question whose answer unblocks the most branches; when two are equal, ask the cheaper one first.

- **One question per message.** Give your **recommended answer** with it, so the requester can reply "agree". Offer choices when there are few real options.
- Raise interactions with other features only when they exist in the repository or the ticket mentions them; do not invent features to ask about.
- Ask about behavior and outcomes in the requester's language: who does what, what they see or get, what must never happen, what happens when something is missing, invalid, duplicated, too late or not allowed. Not about classes, tables or endpoints.
- Cover, in roughly this order: the goal and who it is for; the main flow; the rules and limits (amounts, dates, statuses, permissions); failure and edge cases; what is explicitly out of scope; existing behavior that must not change; anything that affects other systems or another repository.
- When an answer raises a new branch, follow it. When an answer contradicts an earlier one, point it out and ask which stands.
- Separate **must-have** from **nice-to-have** as you go; ask when it is unclear, and if the requester labels only some items, ask about the rest.
- Restate any assumption you are about to rely on and ask for confirmation.

If the requester says "I don't know" or does not answer, do not guess silently: record it as an **open question** with your recommended answer, mark the branch blocked, and move on to branches that do not depend on it.

## 3. Stopping rule

The interview is finished when every branch has an answer or is parked as an open question, and nothing is being assumed silently. Then say so, list what is settled, and ask the requester to confirm that you share the same understanding before you write scenarios. Until they confirm, the scenarios are **Draft**; if they do not reply, say so and deliver them as Draft. If there is nobody to answer (an unattended run or a ticket with no requester), do not invent answers: go straight to section 4 using your recommended answers, and mark every scenario that rests on one as **Draft**. The *Confirmed* list then holds only repository findings, and the open questions carry the real decisions.

## 4. Write the scenarios

Write them as text for review. Use the template in `references/scenario-template.md`.

- The repository's wording wins over the template's example names: match existing feature files, and rely on an existing Background instead of repeating it (say you did).
- Match the wording of existing feature files: reuse their step phrasing and domain words so the steps can be reused. Note any deliberate difference.
- Business language only. No endpoints, field names, SQL, class names or UI element names unless the feature is about them.
- One behavior per scenario; a name that states the outcome; concrete values, not "some" or "valid". Choose values that make the rule observable: boundary values, and amounts that expose rounding. Earlier actions that set up state (past orders, a cancelled order) are history and belong in Given; say what happened in business terms.
- Cover the happy path, the edge cases and the failure cases that came out of the interview. Label each **must-have** or **nice-to-have**. Do not pad the set: a scenario nobody asked for and nobody would miss stays out. A case the requester did not mention goes under *Proposed additions*, not in the set. Unattended, the set holds behavior the ticket states or that is near-certain (a refused request for something that does not exist); everything else is a proposed addition or an open question. Tag each Draft scenario's basis: *assumption, near-certain* or *assumption, guess*, so reviewers can triage.
- Mark a scenario **Draft** if it depends on an open question or an unconfirmed assumption, and name the question. If a blocked branch cannot be expressed without inventing features, leave out the scenario and keep the open question.
- Steps or outcomes the repository cannot express yet (a new status, a new kind of record) go in *New wording needed*, described as what the actor can observe, not as design. They are questions for the design step.
- Give every scenario an id (S1, S2, ...) so tickets, plans and tests can refer to it.

## 5. Hand-off

Present: the confirmed assumptions, the open questions (each with its recommended answer and who can answer it), out-of-scope items, and the scenarios. Then ask where they should go (when nobody can answer, deliver the output as text and put that question in it). Offer: pasted into the tracking tool the team uses (Jira, GitHub issues or another) as a comment or in the ticket's acceptance-criteria field; saved as a feature file in the repository for review; or kept as text. Do not write feature files or step code unless asked. The skill never marks anything *Approved*; that is for the requester or team to do. Only scenarios that are not Draft and have been approved go to the Cucumber implementation step; say this.

## 6. Red flags

- Asking something the repository could answer.
- More than one question in a message.
- A recommended answer missing.
- Scenarios that mention screens, endpoints or tables.
- "Should", "appropriate", "quickly" or "valid" left in a scenario without a concrete value.
- Scenarios written before the requester confirmed the shared understanding (unless nobody can answer).
- Padding the set with cases nobody asked for.
- Changing the wording of approved scenarios later without asking.
