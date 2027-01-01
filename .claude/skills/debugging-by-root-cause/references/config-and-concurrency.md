# Configuration and concurrency

## Missing, misnamed or mistyped configuration
Symptoms: `NaN`, `null`, `undefined`, wrong defaults, behavior that differs only in one environment.
- Print the effective configuration the code sees in the failing environment (names and value types, without secrets) and compare it with what the code reads, name by name. A variable that is set under a different name silently falls back to a default or `undefined`.
- Environment values are strings. Check conversion (numbers, booleans, lists) and what happens when a value is absent or empty.
- Check which profile, file or source wins when several define the same key.
- Tests that set their own variables can hide a mismatch with the real environment; compare the test's setup with the real one.
- Proposed hardening (only when asked): validate configuration at start-up and fail fast with the missing name.

## Shared mutable state and races
Symptoms: wrong data for the wrong user, failures only under load or in the full suite, results that change with timing, deadlocks after adding locks.
- Look for static or singleton fields that hold per-request or per-user data, shared caches and maps, non-thread-safe classes used by many threads (formatters, builders, mappers with fields), and thread-locals that are never cleared.
- Reproduce with many threads or repeated runs, and log the thread and request id next to the value at each write and read; look for a read that sees another request's write.
- Adding locks or concurrent collections around one access usually moves the problem; the cause is that the state is shared at all. Expect each partial fix to expose another access of the same state, which is a signal to go to the three-failed-fixes report rather than to keep patching.
- Verify a fix with the concurrent reproduction, not with a single-threaded test only.
