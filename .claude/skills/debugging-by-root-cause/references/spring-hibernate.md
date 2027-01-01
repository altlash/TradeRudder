# Spring and Hibernate

Look here for Java backend problems. Evidence first, then the usual suspects.

**Get the evidence**
- In shared or production environments use the logs that already exist; turning on logging there needs approval. Locally, turn on SQL logging for the failing run only (`logging.level.org.hibernate.SQL=DEBUG`, and bind parameters at TRACE if needed: `logging.level.org.hibernate.orm.jdbc.bind=TRACE` on Hibernate 6, `logging.level.org.hibernate.type.descriptor.sql=TRACE` on Hibernate 5; or statistics via `spring.jpa.properties.hibernate.generate_statistics=true`, since a bare `hibernate.*` key in a Spring Boot properties file is ignored). Count statements per request.
- Read the full stack trace including "Caused by". Note the first frame in your own package.
- Check transaction state at the boundary: is there an active transaction (`TransactionSynchronizationManager.isActualTransactionActive()`), which propagation applies, where does it start and end.
- Check which bean was injected (proxy or target, which profile, which configuration) when wiring looks wrong. Start-up logs and the conditions report show why a bean was or was not created.
- For Cucumber runs, read the scenario's own output and the application log for that scenario; run one scenario alone to see if the failure depends on order.

**Usual suspects**
- **After a Spring Boot or configuration upgrade:** compare the old and new effective configuration. `spring.jpa.open-in-view` (default true, often turned off on purpose) decides whether the session stays open through the web layer, so turning it off surfaces lazy loading done in controllers or mappers.
- **Lazy loading:** `LazyInitializationException` means the association was read outside its session or transaction. Find the read and the transaction boundary; do not just switch to eager fetching.
- **N+1 queries:** many similar SELECTs per request. Look for loops over entities touching associations; fix with a fetch join, entity graph or batch fetching at the query that needs it.
- **Transactions:** `@Transactional` ignored on self-invocation, private or non-public methods, or a class that is not a Spring bean; read-only transactions that write; rollback only on unchecked exceptions by default; a transaction that commits after the response is built.
- **Persistence context:** stale entities, changes flushed late or not at all, `equals` and `hashCode` on entities, detached versus managed objects.
- **Test data and isolation:** `@Transactional` tests that hide a commit problem; tests that depend on leftover rows.
- **Configuration:** profile and property differences between environments, a property that silently falls back to a default.
