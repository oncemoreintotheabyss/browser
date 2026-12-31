# XMLHttpRequest reads its body as it arrives

`XMLHttpRequest` sends through the page's `ResourceFetching.fetchStreaming`, as `fetch()` does, and reads the body a piece at a time, each piece a task, until it ends, fails, or the request is aborted, times out, or is opened again, which cancels it.
A piece fires `readystatechange` and `progress` when 50 ms have passed since a piece last did, as the standard says.
The end of the body fires `progress` only when no piece told the whole body already, where the standard always does: shipping engines leave the repeat out, and `xhr/send-response-event-order.htm` and `xhr/progress-events-response-data-gzip.htm` fail with it.
The 50 ms are read from the page's own clock, `Date.now()`, as the timeout is, so that a test page's virtual clock governs both; that clock does not move while a page run waits for the network, so `xhr/event-readystatechange-loaded.any.js` sees one loading step (#1663).
A progress event's `total` is Fetch's "extract a length" of `Content-Length`, through `FetchHeaderRules.extractedLength(from:)`, and 0 with `lengthComputable` false when there is none.
Beyond the standard, the length is also unknown for a response with a `Content-Encoding`, and once the body outgrows it: the header counts encoded bytes and the events count decoded ones, so `loaded` would pass `total`, which `xhr/progress-events-response-data-gzip.htm` forbids.
The XHR algorithms (states, events, the response types) are binding script, as the `fetch()` classes are; header validity, URL parsing, MIME types, and text decoding come through the host.
A synchronous request goes through `ResourceFetching.fetchSynchronously`, which answers before it returns, and runs the end of the body without `progress` events, as the spec's synchronous branch does.
Rejected: failing a synchronous request as a network error until the fetcher could answer one, which would pass every test that expects a `NetworkError` from a synchronous request for the wrong reason.
Rejected for now: rewriting the charset of an author's `Content-Type` to UTF-8, which needs MIME type serialization with parameter order kept, which `MIMETypeParsing` does not give (#1657).
