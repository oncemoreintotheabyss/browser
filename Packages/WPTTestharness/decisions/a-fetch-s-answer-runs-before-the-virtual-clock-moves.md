# A fetch's answer runs before the virtual clock moves

`PageFetches` holds each answer from the caller's fetcher and the run hands it to the realm as a task; while a fetch waits for its answer, the clock does not move, so a page that fetches and then times out does so on the same virtual clock as one that does not fetch.
Timers already due at the current time still fire while a fetch waits (#2336), as a browser runs its queued tasks while the network works: a `postMessage()` or a zero `setTimeout()` does not wait for a slow fetch.
A timer due within 10 ms also fires, moving the clock to it, once the page has waited 100 ms of real time for the network while that timer was next (#2257): a browser fires such a timer long before any answer comes, and a test such as `request-keepalive-quota.html`'s `wait(1)` between two slow fetches relies on it.
A timer further off still loses to a slow fetch.
Only the `async` run takes a fetcher: the synchronous one cannot wait for a network, and its callers (Selectors, Style, Fetch's class tests) need none.
Rejected: spinning the main run loop inside the synchronous run.
Rejected: racing any timer up to a second off against the network in real time, with a grace past its delay (fixed, or growing with the delay), or counting only the time the main actor was free.
Fetch's tests run sixteen pages at once on the main actor, which delays answers by up to seconds, so a race on a margin of tens or hundreds of milliseconds (`xhr-timeout-longtask.any.js`'s 50 ms) passed or failed by load.
