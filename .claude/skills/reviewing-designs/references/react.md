# React overlay

Apply when the design involves a React frontend.

- **State:** Who owns each piece of state: component, shared store, server cache or the URL? What must survive a reload or be shareable as a link?
- **Async states:** Loading, empty, error and partial-data behavior for every request; retries; what the user sees when the backend is down or slow.
- **API contract:** What the frontend assumes about the backend (names, defaults, response shape) and what happens if the backend ships later or earlier; feature flags; deployment order across the two repositories.
- **Security:** Where tokens are kept; escaping of untrusted content; which actions the UI hides but the server must still forbid.
- **Accessibility:** Keyboard use, labels and focus, contrast, screen reader behavior for new controls.
- **Performance:** Large lists, rerender hot spots, bundle size added, request volume per interaction.
- **Resilience:** Error boundaries; stale data after a failed update; optimistic updates and conflict handling.
- **Compatibility:** Supported browsers and devices; internationalization and formatting.
- **Testing:** Behavior tests with React Testing Library rather than implementation details; how the new flow is verified end to end.
