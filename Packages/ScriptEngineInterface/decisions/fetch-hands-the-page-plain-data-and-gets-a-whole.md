# `fetch()` hands the page plain data and gets a whole response back through a callback

`ResourceFetching` takes the request the `Request` constructor made and answers once, through a completion the page calls as a task of its event loop, as `TimerScheduling` fires timers: the page decides when the response's task runs, so a test runner can run it on a virtual clock.
Rejected: an `async` method, whose answer would resume in a task the page cannot order against its timers.
The response is already filtered; no upload streams yet.
`fetchStreaming` answers with the head and a body the engine pulls a piece at a time, each answer a task as well, and returns a fetch the engine cancels on abort (#1909).
Pulled rather than pushed, because Fetch reads the connection only as the body is read: that is its backpressure, and a pushed body would need a buffer without limit.
It has a default over the whole-body `fetch`, so a page that streams nothing implements nothing new.
