# Date.now() is the wall clock plus the time the virtual timers skipped, less the time spent waiting for the network

A page's `Date.now()` returns the wall clock plus the virtual time its timers have jumped (`PageClock`), so a page that polls until the clock passes a time (`File-lastModified.html`'s `step_wait`) sees it pass, and `performance.now()`, which reads `Date.now()`, follows.
The real time the run spends waiting for an answer from the network (a fetch, a body read, a `cookieStore` call) is taken off again (`PageClockOffset`, #2159), so a fetch takes no time on the page's clock, as it takes none on its timers, which do not fire while it waits.
Without that, a page that times a reconnection (`format-field-retry-bogus-2.any.js` allows 250 ms around a one-second retry) passed or failed by how loaded the machine was.
Time a script spends running still counts, so a page that spins until the clock passes a time (`xhr-timeout-longtask.any.js`) still ends.
`new Date()` with no arguments and `Date()` called as a function read the same clock, through a wrapper that takes the place of the global `Date` and keeps its prototype, statics, `name`, and `length` (`format-field-retry` times a reconnection with `new Date().getTime()`).
The wrapper is not the engine's own function, so `Function.prototype.toString` shows its source; no test page we run checks it.
The clock stays monotonic and close to real time at the start, so a page comparing it with a server's time still sees a plausible clock.
Rejected: a clock that starts at a fixed time and only moves with the timers, which would stand still while a script spins on it.
Rejected: moving the virtual timers on by the real time a fetch took, which keeps a slow fetch's time on the clock and lets timers fire during a fetch that a page races them against.
A page that loops on fetches until the clock passes a time (`abort/general.any.js`'s ten-second guards) now loops until what it waits for happens; a run that never ends is stopped by the test's time limit.
