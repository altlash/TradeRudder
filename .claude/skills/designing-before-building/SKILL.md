---
name: designing-before-building
description: "Turns a rough idea or change request into an approved design through short structured dialogue before any plan or code exists. Classifies the work as a spike, a bounded change or an architectural change, asks one question at a time, proposes two or three approaches with a recommendation, and for architectural work writes a design document to docs/design/. Hard gate - nothing is implemented until the design is approved. Use when the expected behavior is known but how to build a new feature, subsystem, integration or behavior change is not settled, or the user says brainstorm, design this, how should we build, or let's think this through. Not for pinning down unclear requirements (use requirements-to-scenarios first) or for a research question that picks between named libraries, services or tools (use spiking-and-deciding)."
metadata:
  version: "1.3"
  upstream: "obra/superpowers brainstorming (MIT)"
---

# Designing before building

Help turn an idea into a design that a person can recognize, correct and approve. The design should also be readable later by someone who was not in the conversation: a junior developer picking up the work, or a client reviewing the approach.

## 1. Classify first, out loud

Before your first question, say which path this is, so the user can override it ("this looks bounded, so I'll present a short design here rather than write a document").

- **Spike:** a feasibility question ("can we...", "is it possible...", "quick and dirty is fine") whose output is an answer, not code to keep. State the question and what you will try in two or three sentences, get a nod, investigate as cheaply as correctness allows, and report a recommendation. No design document. Anything you built is labeled throwaway. If the answer is "yes, build it", the report becomes the starting point for an architectural design; building it is a new request and gets its own classification.
- **Bounded:** a well-scoped change to a flow that already exists in this repository (a new flag, a small endpoint, a one-file fix). You must be able to read the flow being changed. If the repository is simply not available to you, ask the user to attach it or point you to the code before classifying; do not treat missing access as a reason to call the work architectural. Ask the questions that matter, present a short design in chat (a few sentences to a few short paragraphs), and stop for approval. No design document.
- **Architectural:** a new project, a new subsystem, a change to how components fit together, or a change to an interface others depend on. Follow the full process below.

If unsure between two paths, take the heavier one. The path only moves up: if hidden complexity appears mid-task, stop, say so and step up. Being familiar with a kind of application does not make new work bounded; when no such flow exists in the code, it is architectural. A change to an interface others depend on (a public API, shared schema, event format) is architectural even if small.

## 2. Hard gate

Until the design is approved, do not write product code, scaffold, install dependencies, create external resources, or start a plan. Reading the project is fine. A spike may run throwaway code in a scratch directory, but creates no cloud or external resources and changes nothing in the project; ask before installing anything. A reply approves only what was actually presented: approval of an idea is not approval of a design, and approval of a chat design is not approval of a document that does not exist yet. If the user changes the design after approving, re-present the changed design and get a fresh yes. If the user says "just do it", still present the design at the size the path calls for.

## 3. Understand the idea

1. **Explore first (read-only).** Look at the relevant files, docs and recent history. Follow existing patterns. Anything you cannot read or verify (code you cannot see, volumes, service limits) goes into the design as a stated assumption.
2. **Check scope.** If the request bundles several independent subsystems, say so before refining details. Help split it into pieces, agree an order, and design the first piece only.
3. **Discover intent.** Find the outcome wanted, who it is for and what success looks like. If that is missing, ask one focused question about purpose before proposing features or an approach. If the request already states it, reflect it back instead of asking again.
4. **Ask one open question per message**, multiple choice when possible (use the question tool if the session has one, otherwise plain text). A request to confirm your understanding is not a question. Focus on purpose, constraints and success criteria. On the bounded path keep steps 3 to 5 short: a two-line understanding note is enough.
5. **Write back your understanding** in a short note: intended outcome, constraints, success criteria, with what the user said kept apart from what you assumed. Invite correction and fold it in before treating it as the brief.

## 4. Explore approaches

Propose two or three approaches with trade-offs. Lead with your recommendation and say why. Remove anything unnecessary from every option (YAGNI). Where existing code has problems that affect this work, include a targeted fix; do not propose unrelated refactoring.

## 5. Present the design in sections

Present one section per message, scaled to its difficulty: a few sentences if simple, up to 200 to 300 words if subtle, and ask whether it looks right before moving on. Architectural designs cover architecture, components, data flow, error handling and testing, plus security and privacy, cost, and scale or failure behavior where they apply. A bounded design covers only what the change touches. Prefer small units with one purpose and clear interfaces, so each can be understood and tested on its own. Use a Mermaid diagram when a picture is clearer than prose. Text and Mermaid only: do not produce mockup images or launch a visual tool.

## 6. Write the design document (architectural path only)

Save to `docs/design/YYYY-MM-DD-<topic>.md` (create the folder if needed), using the team's own location and naming if it has one. Do not commit unless asked. If you cannot write files in this session, print the document and say where it should be saved. Write plain language and define terms, for a reader with no context. Sections:

1. **Status** (Draft, then Approved with the date; add an approver's name only if the user gave one)
2. **Goal and success criteria**
3. **Non-goals**
4. **What we know and what we assumed**
5. **Chosen approach**, and **alternatives rejected** with the reason
6. **Design:** components and their interfaces, data flow, error handling, how it will be tested
7. **Risks and open questions**

Then review it with fresh eyes and fix problems inline: placeholders or "TBD", contradictions between sections, scope too large for one plan, requirements that could be read two ways (pick one and state it). Ask the user to review the written file and wait. On changes, edit and re-check.

## 7. Stop at approval

When the user approves (for a bounded change: the chat design; for architectural work: the written document), stop. For architectural work, first set the document's Status to Approved with today's date and report the file path; a bounded design has no file. A spike simply ends with its report. Do not write a plan, break down tasks, or invoke another skill unless the user asks.

If an approved document must change later, add a dated entry under a **Changes** heading, set Status back to Draft, and get approval again.

## 8. Red flags

| Thought | Reality |
|---|---|
| "Too simple to need a design" | Bounded work needs only a two-sentence chat design, but it still needs a yes. |
| "I'll call it bounded to skip the document" | Reaching for a label to skip work means doubt. Take the heavier path. |
| "They liked the idea, so I can start" | The gate is approval of the design that was shown. |
| "It grew, but I'm nearly done" | Stop and re-classify upward. |
| "The spike works, so I'll keep the code" | Keeping it is a new request. Classify it. |
| "I'll ask everything at once" | One question per message. |
