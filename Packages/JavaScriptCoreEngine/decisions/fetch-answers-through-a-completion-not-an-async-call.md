# fetch() answers through a completion, not an async call

The page's `ResourceFetching` answers through a completion that the page runs as a task, so answers are ordered against its timers (#1466).
Rejected: an `async` method, which would resume on whatever executor finishes it, outside the page's task order.
An aborted `fetch()` rejects at once and drops the late answer.
Bodies cross Swift and JavaScript as byte strings, one character per byte, as header values already do.
