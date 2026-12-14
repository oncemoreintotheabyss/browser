# `fetch()` hands the page plain data and gets a whole response back through a callback

`ResourceFetching` takes the request the `Request` constructor made and answers once, through a completion the page calls as a task of its event loop, as `TimerScheduling` fires timers: the page decides when the response's task runs, so a test runner can run it on a virtual clock.
Rejected: an `async` method, whose answer would resume in a task the page cannot order against its timers.
The response is already filtered and its body read whole: no streaming bodies, upload streams, or aborting a request in flight yet; an aborted `fetch()` rejects at once and drops the answer when it comes.
