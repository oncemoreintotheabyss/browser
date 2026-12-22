# Date.now() is the wall clock plus the time the virtual timers skipped

A page's `Date.now()` returns the wall clock plus the virtual time its timers have jumped (`PageClock`), so a page that polls until the clock passes a time (`File-lastModified.html`'s `step_wait`) sees it pass, and `performance.now()`, which reads `Date.now()`, follows.
`new Date()` with no arguments and `Date()` called as a function read the same clock, through a wrapper that takes the place of the global `Date` and keeps its prototype, statics, `name`, and `length` (`format-field-retry` times a reconnection with `new Date().getTime()`).
The wrapper is not the engine's own function, so `Function.prototype.toString` shows its source; no test page we run checks it.
The clock stays monotonic and close to real time at the start, so a page comparing it with a server's time still sees a plausible clock.
Rejected: a clock that starts at a fixed time and only moves with the timers, which would stand still while a fetch is pending and break pages that time a fetch.
