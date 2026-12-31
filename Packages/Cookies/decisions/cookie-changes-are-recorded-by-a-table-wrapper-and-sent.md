# Cookie changes are recorded by a table wrapper and sent as one batch per call

Each store call runs `CookieJar` against a `RecordingCookieTable` around its table, which notes every insert and removal, and compares each cookie the call leaves with the one it found, so that a replaced cookie is one change, and a cookie set again unchanged or set already expired where there was none is no change, as the Cookie Store API counts them (issue 3860).
When a cookie was created or last used does not count, but its expiry time does.
The comparison costs one lookup by key for each cookie a call stores.
The store sends the call's changes as one batch to every `changes()` stream and every `observeChanges(_:)` function while it still holds the table's lock, so batches arrive in the order the calls made them.
The bulk removals of `CookieTable` return what they removed (SQLite's `DELETE … RETURNING`), so recording needs no second query.
Rejected: diffing the table before and after each call, which reads every cookie on every request.
Rejected: having `CookieJar` return changes from each algorithm, which threads bookkeeping through the storage model and the excess-cookie removal.
Rejected: a `changes()` requirement on `CookieStore` itself, which would break the app's own conformer; it is `ObservableCookieStore`.
`ScriptCookieStore.changeLists(for:)` filters with the bundled public suffix list, not the store's, which differs only in tests that give a store another list.
