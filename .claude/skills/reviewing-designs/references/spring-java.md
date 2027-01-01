# Spring and Java overlay

Apply when the design involves a Java or Spring backend.

- **Transactions:** Where do transaction boundaries sit, and do they wrap remote calls? Self-invocation that bypasses the proxy; lazy loading outside a transaction; N+1 queries.
- **Jobs and consumers:** Scheduled jobs and message consumers running on several instances: what prevents double processing (lock, unique constraint, idempotent handler)? What happens when an instance dies mid-run?
- **Connection and thread pools:** Pool sizes against database limits and instance count; async executors and their queue bounds; timeouts on every outbound call.
- **Persistence:** Schema migration tool and how changes stay backward compatible with the running version; entity changes versus the actual schema; pagination and unbounded `findAll` style queries; index support for new queries.
- **API contract:** Backward-compatible changes only, or versioning; validation at the boundary; a consistent error format; behavior when optional parameters are absent.
- **Security:** Authorization enforced in the service layer, not just the controller; method security; data exposed in responses or logs; secrets in configuration rather than code.
- **Configuration:** Profiles and per-environment differences; feature flags; safe defaults when a setting is missing.
- **Operations:** Health and readiness endpoints, metrics and log correlation, graceful shutdown.
- **Testing:** Unit, slice and integration coverage as the repository already does it (including Cucumber scenarios where used); can the risky behavior be tested without production data?
