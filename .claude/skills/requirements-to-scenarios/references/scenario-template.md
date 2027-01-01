# Output template

Keep this structure. Fill every section; write "None" where empty.

```
# <Feature name>: scenarios

Source: <ticket or request>   Date: <date>   Status: Draft (awaiting confirmation) | Draft (open questions remain) | Confirmed (awaiting approval)   (Approved is set by the requester or team, never by the skill)

## Confirmed
- <decision or assumption the requester confirmed, one line each; unattended: repository findings only>

## New wording needed
- <step or outcome the repository cannot express yet, as what the actor can observe>; <or: None>

## Open questions
- Q1: <question> - recommended: <answer> - who can answer: <role, name, or other team or repository> - blocks: S3, S5

## Out of scope
- <item>

## Scenarios

### S1 (must-have): <outcome in plain words>
Given <starting situation with concrete values>
And <more context, only if needed>
When <the one action or event>
Then <the observable outcome>
And <more outcomes, only if needed>

### S2 (must-have, Draft - depends on Q1; assumption, near-certain): <...>
...

### S3 (nice-to-have): <...>
...

## Proposed additions (not in the set)
- <case>: <why it might matter>
```

## Style rules
- Given sets up state, When is one action, Then states what the actor can observe. Do not put an action in a Given or an assertion in a When.
- A When that needs an earlier action treats that action as a Given (history).
- Use the same names for people, products and statuses everywhere: "a customer Ann", "an order of 3 pens at 2.00 each" (unless the repository's feature files word it differently, in which case they win).
- Scenario Outline with an Examples table only when several rows are the same behavior with different data, and say the table is complete.
- A Background only for lines every scenario needs, at most four lines.
- A scenario that cannot fail is not a scenario: each Then must be something that could be false.

## Example

```
### S1 (must-have): Bulk promo code takes 20% off a large order
Given a product "pen" priced at 2.00
And a promo code "BULK" that takes 20% off orders of 10 or more items
When Ann orders 10 pens with the code "BULK"
Then the order total is 16.00

### S2 (must-have): Bulk promo code is refused on a small order
Given a product "pen" priced at 2.00
And a promo code "BULK" that takes 20% off orders of 10 or more items
When Ann orders 9 pens with the code "BULK"
Then the order is refused
And the message says the code needs at least 10 items
```
