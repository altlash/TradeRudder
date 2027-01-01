# React

**Get the evidence**
- Reproduce in the smallest case: the failing component test, or the exact user steps. Read the browser console (errors and warnings) and the network tab (status, payload, timing).
- For a failing React Testing Library test, read the printed DOM and the accessible roles and names it lists; the element you want may be missing, hidden, or not yet rendered.
- Log props, state and the value the effect uses at the moment of failure, before the operation.

**Usual suspects**
- **Effects:** missing or wrong dependency arrays, effects that run twice in development with strict mode, missing cleanup (timers, listeners, subscriptions, aborted requests), effects used to derive state that should be computed during render.
- **Stale closures:** a handler or effect reading old state or props; check which render it was created in; use functional updates or the right dependencies.
- **State:** mutating state in place, state that should live higher or lower, derived state copied from props and going stale, batched updates read too early.
- **Async and data fetching:** race conditions between requests (the older response arrives last), unmounted components setting state, loading and error states not handled, caches showing old data.
- **Keys and identity:** unstable or index keys causing state to jump between list items.
- **Tests:** not awaiting asynchronous updates (`findBy*`, `waitFor`), missing providers, timers, mocks that hide the real behavior.
