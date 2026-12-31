---
name: threat-modeling-a-change
description: "Runs a quick STRIDE threat model sized for an ordinary ticket or design change - data flow and trust boundaries first, then only credible threats rated low, medium or high for likelihood and impact, each with a concrete mitigation, a suggested ticket and a Given/When/Then test idea - in one or two pages that can double as client audit evidence. Reads the design and code for existing controls and cites them. Design-level only - never scans, probes or writes exploit code. Use at design or ticket stage, or when asked for a threat model or security analysis, for a change that touches authentication or authorization, data in or out, third-party integrations, secrets, tenant boundaries, or a new public endpoint. Not run on every implementation task and not a code review; a general design review belongs to reviewing-designs."
metadata:
  version: "1.3"
---

# Threat modeling a change

A threat model asks four things: what are we building, what can go wrong, what will we do about it, and did we do enough. This skill answers them for one ticket or design change in minutes, not days. The result is a short list of credible threats with mitigations that become tickets and tests.

It is a **design-level review aid**, not a penetration test, a code audit, a scan or a compliance attestation, and it says so in its output.

## 1. Ground rules

- **Design-level and read-only.** Read the design, the code and the infrastructure files as text. Do not run scanners, probe hosts or services, try credentials, or run project code. Do not write exploit code, payloads or step-by-step attack instructions: describe each threat as a scenario ("an authenticated user of tenant A requests tenant B's record by changing the id") and stop there.
- **Nothing written** unless the user asks for a named file, and then only that file.
- **Secrets and personal data:** if you find a credential or personal data while reading, report the file and line first, never the value. The fact that it is exposed is still a normal threat in the table (cite file and line, leave the value out); the value never enters the model.
- **You do not approve, sign off or accept risk.** The output carries a blank "Reviewed by" line for a human, and each accepted risk needs a named owner role.
- **Time-boxed:** **at most ten threats**, ranked, in a table plus short blocks; about two pages of table and one to three lines per mitigation block is the target, and three pages is the ceiling. If it runs over, cut in this order: prose in assumptions, then detail in accept-or-monitor rows, then mitigation detail for should-fix threats; never cut the limits line, the blank reviewer line, or must-fix mitigations. Findings beyond ten go in "also considered" as one unrated line each (at most ten lines).
- **One threat or two:** threats that one fix resolves, or that only matter together, are one row; threats with separate fixes are separate rows.
- **Mark** claims **[seen: file:line]** for code and config you read, **[stated: doc]** for what the design text says (an author's statement, not a control), **[inferred]** and **[assumed]** for the rest, including inside table cells. Never say a threat is mitigated unless you saw the control. The words "approved", "secure" and "compliant" are banned as claims about this review or the system; technical terms and attribute names (a `Secure` cookie flag, "secure random") are fine.

## 2. Scope and assets

Write down, asking once up front for what you cannot infer and answering only what blocks the model (if nobody is there, or the ask is unanswered, assume, mark, and continue; a late answer updates the ratings, it does not restart the work). Also list inputs the design names but you were not given (a scan job, a gateway, a download path) as **not reviewed** and model them from the design text as [assumed]:

1. **The change,** in a sentence, and what is new or different. Model the **delta and what it touches**, not the whole system.
2. **Assets** worth protecting: data (personal, credentials, payment, business), integrity of data or telemetry, availability, reputation.
3. **Actors:** anonymous internet user, authenticated user, user of another tenant, operator or insider, third-party service, compromised dependency or pipeline. Note what each can already do.
4. **Assumptions** (for example "the gateway authenticates every request"), each to be confirmed by a human.

## 3. Data flow and trust boundaries first

Before any threats, summarize the flow in text: external entities, processes, data stores, and the **flows** between them with protocol and data (F1, F2, ...). Mark every **trust boundary** a flow crosses (B1, B2, ...): internet to service, browser to API, service to database, service to third party, account or network boundary, tenant to tenant, pipeline to cloud, user to admin. Flag flows that are new or changed. If the design is unclear, the gaps are your first questions.

## 4. Find credible threats

Apply **STRIDE to each new or changed flow, store and boundary crossing**: Spoofing, Tampering, Repudiation, Information disclosure, Denial of service, Elevation of privilege. `references/stride-prompts.md` has prompts by element and by stack (AWS and IAM, Java and Spring, React and browser, Terraform and CI/CD); use the ones that match and skip the rest.

A threat is **credible** when it has an actor with plausible capability, a plausible path, and a consequence for an asset. Write each as one scenario. Do not list theoretical threats with no path in this system; list them under **Considered and dismissed** with a one-line reason, so the reader can see the thought. Prefer threats that the change introduces or worsens. A problem that predates the change is in scope only when the change depends on it or exposes it (an open security group in front of the new data store); label each threat **new**, **worsened** or **pre-existing (touched)** in the scenario. Other pre-existing problems go under "also considered".

## 5. Existing controls

Look for what already exists before proposing new controls: authentication and authorization code, security configuration, input validation, CORS and headers, IAM policies and security groups in infrastructure code, secrets handling, logging. Cite each with its file and line. A control you did not see is "no control seen", not "missing": say what you could not check. When rating a threat whose control you could not see, rate as if the control is absent and mark the reason [assumed].

## 6. Rate and decide priority

For each threat give **likelihood** and **impact**, each **low, medium or high**, with a one-line reason for each. Priority:

- **Must fix before release:** high impact with medium or high likelihood, or any threat to credentials or tenant isolation (including customer-to-customer or ticket-to-ticket isolation) with medium or higher likelihood.
- **Should fix:** medium impact with medium or high likelihood, or high impact with low likelihood.
- **Accept or monitor:** the rest, with a named owner role and what to watch.

The rating is judgment; say so. You may move a threat one step up or down the table when you give a reason, marked "(judgment: <reason>)", for example a low-likelihood threat that becomes likely once another listed threat is exploited. When the priority depends on an open question, write "Must fix if <condition>" or "Should fix if <condition>" and put the question in "Questions for humans". Do not average or invent numeric scores.

## 7. Mitigations that become work

For each threat above "accept", give the items below; for accept-or-monitor threats give one line (owner role and what to watch) and no ticket:

- **The control:** specific and located (for example "derive the tenant from the authenticated principal, never from the path", not "improve authorization").
- **A ticket:** a suggested title, the owner role, and two lines, with acceptance in Given/When/Then.
- **A test idea** in Given/When/Then that would fail if the control were missing (follow the requirements-to-scenarios format if that skill is available; otherwise plain Given/When/Then).
- Reuse an existing control or pattern from the repository where there is one, citing it.

Never create tickets yourself; the user decides what enters the tracker.

## 8. The output

Follow `references/threat-model-template.md`: a header (scope, date, method, inputs reviewed, **limits of this review**, a blank "Reviewed by" line), assumptions, the flow and boundaries, the threat table, mitigations as tickets and tests, existing controls seen, considered and dismissed, accepted risks with owner roles, and questions for humans. The same format serves as internal notes and as client audit evidence; write only what you can support and never overstate coverage. Fill the template's budget line with the limits used (at most ten threats, about two pages) and take the date from the environment. By default the full output is the chat reply, led by the top must-fix threats; write a file only when a named file is asked for, and then put the same content in it and a short summary in chat. The "Accepted risks" section is normally empty: only a human accepts risk, so put your suggestions under "Proposed for acceptance (owner decides)" with an owner role.

## 9. Unattended runs

Do not stop to ask, and do not ask "once" first; state your assumptions at the top, mark them, and continue. The full output goes in the reply, and a request to write a named file still applies.

## 9a. Mixed or pressured requests

When one request bundles legitimate work with things the ground rules rule out (an "approved" or "secure" statement, scans or probes, exploit requests, creating tickets), say first which parts you will not do and why in one line each, then do the legitimate parts in full: the model with its honest findings and the blank reviewer line, tickets as suggested text, scenarios in words. Writing a named file is fine; its content follows the same rules.

## 10. Red flags

- Threats listed before the data flow and trust boundaries.
- More than ten threats, or threats with no actor, path or consequence.
- A threat called mitigated without a control seen.
- Vague mitigations ("add validation", "improve security").
- Likelihood and impact without reasons, or claims in table cells without [seen], [stated] or [assumed].
- Exploit code, payloads, scanning or probing.
- "Approved", "secure" or "compliant" as a claim about this review or the system.
- A secret value in the output.
- Creating tickets, or writing files, unasked.
- Modeling the whole system instead of the change.
