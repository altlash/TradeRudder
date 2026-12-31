# React checklist

- **Effects and state:** dependency arrays, cleanup (timers, listeners, requests), effects used to derive state, stale closures, state mutated in place, state held at the wrong level, derived state copied from props.
- **Async:** race conditions between requests, setting state after unmount, loading, error and empty states all present, retries and cancellation.
- **Rendering cost:** unstable keys (index keys on changing lists), work in render that should be memoized or moved, large lists without virtualization, needless re-renders from new object or function props where it matters.
- **Accessibility:** semantic elements, labels for inputs, keyboard access and focus handling, roles and names that tests also use, contrast and non-color cues.
- **Security and data:** no `dangerouslySetInnerHTML` with unsanitized content, tokens not stored where scripts can read them without reason, no secrets in the bundle, links with `rel` where needed.
- **API use:** errors handled, types or schemas for responses, no duplicated fetching logic, environment configuration.
- **Tests:** React Testing Library queries by role or label, user events, awaited async updates, assertions on what the user sees, no tests of internals or snapshots standing in for behavior.
- **Design:** component size and responsibility, props drilling versus context, reuse of existing components and hooks.
