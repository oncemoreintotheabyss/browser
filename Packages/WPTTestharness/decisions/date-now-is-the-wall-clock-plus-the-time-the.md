# Date.now() is the wall clock plus the time the virtual timers skipped

A page's `Date.now()` returns the wall clock plus the virtual time its timers have jumped (`PageClock`), so a page that polls until the clock passes a time (`File-lastModified.html`'s `step_wait`) sees it pass, and `performance.now()`, which reads `Date.now()`, follows.
The clock stays monotonic and close to real time at the start, so a page comparing it with a server's time still sees a plausible clock.
Only `Date.now()` is wrapped: `new Date()` with no arguments still reads the wall clock, since replacing the `Date` constructor would change its identity for every page.
Rejected: a clock that starts at a fixed time and only moves with the timers, which would stand still while a fetch is pending and break pages that time a fetch.
