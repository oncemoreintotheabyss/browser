# document.cookie reaches a store through synchronous methods over a lock-guarded table

`SynchronousCookieStore` adds `receiveSynchronously(setCookie:for:)` and `cookieStringSynchronously(for:)` to the `CookieStore` protocol, and both stores implement them as `nonisolated` methods.
Each store's table sits in a `Mutex`, and every call, the actor's own included, runs the `CookieJar` algorithm inside it, so a synchronous call is atomic against concurrent HTTP traffic and the algorithms are still written once.
The stores stay actors, so callers that `await` them do not change.
Rejected: blocking the main actor on the actor's `async` methods with a semaphore, which deadlocks when the actor's work needs the main actor and starves the cooperative pool.
Rejected: turning the stores into classes, which changes every caller's `await` for no gain.
Rejected: a second cache of cookies for scripts, kept in step with the store, which would be a second copy of the storage model.
