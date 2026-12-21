# fetch() answers through a completion, not an async call

The page's `ResourceFetching` answers through a completion that the page runs as a task, so answers are ordered against its timers (#1466).
Rejected: an `async` method, which would resume on whatever executor finishes it, outside the page's task order.
Bodies cross Swift and JavaScript as byte strings, one character per byte, as header values already do.
A response's body is a `"bytes"` stream whose pull reads one piece from the page (#1483), so nothing is read until a script reads, and its high-water mark of zero keeps it from reading ahead.
Swift keeps the page's fetch and body under one small integer ID (`StreamedFetches`), which the scripts hold, as nodes cross as handles.
An abort rejects the promise at once, errors a body still being read with the signal's reason, and cancels the page's fetch or body.
