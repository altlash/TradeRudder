# Java, Spring and Hibernate checklist

- **Transactions:** `@Transactional` on the right layer and public methods of Spring beans; no self-invocation relying on the proxy; read-only where it should be; no long transactions around remote calls; rollback behavior for checked exceptions.
- **Persistence:** lazy loading outside a session, N+1 queries (loops touching associations), missing fetch joins or entity graphs, unbounded queries and missing paging, entities exposed directly through the API, `equals` and `hashCode` on entities, flush and ordering assumptions.
- **Data changes:** migration scripts that are safe on existing data, locks and large updates, backward-compatible columns, indexes for new queries.
- **API and validation:** input validation at the boundary, consistent error responses and status codes, backward compatibility of request and response shapes, no internal details in error messages.
- **Security:** authorization on each new endpoint and on the data it returns (not just authentication), no secrets in code or logs, injection (SQL, JPQL, log), mass assignment, CSRF and CORS changes.
- **Concurrency and state:** shared mutable state in singletons (fields on beans, static caches), thread-safety of mappers and formatters, scheduled jobs running on several instances.
- **Error handling:** exceptions swallowed or logged and rethrown, retries without limits, resources closed, timeouts on remote calls, meaningful logging without personal data.
- **Design:** business logic in controllers or repositories, service layers that only forward, new dependencies, configuration through properties rather than constants.
- **Dates and money:** injected clock, time zones, `BigDecimal` for money with explicit rounding.
