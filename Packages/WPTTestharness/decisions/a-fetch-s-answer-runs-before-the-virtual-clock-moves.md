# A fetch's answer runs before the virtual clock moves

`PageFetches` holds each answer from the caller's fetcher and the run hands it to the realm as a task; while a fetch waits for its answer, the clock does not move, so a page that fetches and then times out does so on the same virtual clock as one that does not fetch.
Timers already due at the current time still fire while a fetch waits (#2336), as a browser runs its queued tasks while the network works: a `postMessage()` or a zero `setTimeout()` does not wait for a slow fetch.
A test that races a timer that is not yet due against a slow fetch therefore always sees the fetch win.
Only the `async` run takes a fetcher: the synchronous one cannot wait for a network, and its callers (Selectors, Style, Fetch's class tests) need none.
Rejected: spinning the main run loop inside the synchronous run.
