# The algorithms are written once, in `CookieJar`, against an internal synchronous protocol, `CookieTable`

Each store is an actor that owns a table and calls the jar without suspending, so a `Set-Cookie` is checked against the store and applied in one step even when requests run concurrently; the SQLite table also wraps each call in a transaction.
Rejected: an actor running the algorithms over an `async` store protocol (each `await` lets another call in between reading and writing, the reentrancy race), and putting the algorithms in each store (two copies to keep in step).
