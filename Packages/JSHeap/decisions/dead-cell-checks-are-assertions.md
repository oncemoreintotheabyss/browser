# Dead-cell checks are assertions

Chosen: reading, writing, or marking a dead row traps in debug builds, which is where tests and the stress mode run.
In release builds a stale index is a bounds-checked read of a dead or reused row: a wrong answer, never memory unsafety.

Rejected for now: a generation count in every value, checked on every access.
It would take 16 of the payload's spare bits and a comparison per access.
Reconsider if stale values turn up in release builds.
