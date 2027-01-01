# Decision record template

Keep it to one or two pages. Every finding carries its inline link.

````markdown
# <Short title: the decision, not the topic>

Status: Proposed   Date: <YYYY-MM-DD>   Decider: <role, or "not named; suggest <role>">   Budget used: <n of N lookups>, prototype: <none / yes>
Research pass dated <date>. Likely to drift: <prices, limits, versions>.
Framing: <confirmed with <who> / confirmed in advance / not confirmed> Assumptions: <list>
Earlier decisions found: <record and whether this supersedes it, or "none found">

## Question
<one sentence> Feeds: <the decision and what happens next>.

## Constraints and criteria
Constraints: <stack and versions, budget, timeline, client rules>.
| Criterion | Must or nice | Why it matters |
|---|---|---|

## Options
1. <option> (favored by <who>, if anyone)
2. <option>
3. <do nothing / keep current>, if real

## Evidence
### <Capability 1, for example Spring Boot integration>
- <Option A>: <claim with [inline link](url)>. <Quoted number [with source](url), read <date>.>
- <Option B>: <claim>. The documentation does not state <X> (<no reference found after searching "<terms>" in <where>>).
- My judgment: <labeled inference>
### <Capability 2>
...
### Prototype (only if run)
Hypothesis and pass mark: <...>. Environment and versions (CPU count, runtime, sandbox or not): <...>. Commands or script (inline) and actual output: <...>. Labeled "prototype, not production"; timings indicative. Not shown: <scale, real data, ...>. Cleaned up: <what was installed or started and removed>.

## Comparison
| Criterion | Option A | Option B | Option C |
|---|---|---|---|
| <criterion> | <result, link or note> | | |

## Recommendation
**<One option.>** Confidence: <high / medium / low>, because <reason> (scale defined in the skill). <If close: the criterion that tips it.>

## Consequences
Good: ...  Bad or harder: ...  Cost to reverse: ...

## What would change this
- <specific trigger>
Open unknowns: <list>

## What could not be checked
<pages blocked or not read and why, items the fetch summary omitted, criteria not researched because of the budget; fetch tool returned summaries: yes/no>

## Incidental findings
<problems noticed in the project outside the question, by location, never values; or "none">

## Next steps
<who does what, including any prototype or question for a human>
````

If the spike is **Inconclusive**, replace Recommendation with: what was learned, what remains unknown, the cheapest next step and its cost, and a recommendation under uncertainty (usually the most reversible option).
