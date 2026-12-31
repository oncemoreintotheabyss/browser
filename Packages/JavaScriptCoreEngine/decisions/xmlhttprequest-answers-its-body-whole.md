# XMLHttpRequest answers its body whole

`XMLHttpRequest` sends through the page's `ResourceFetching`, as `fetch()` does, so its body arrives whole: the response runs headers received, one loading step with one `progress` event, and the end of the body in the same task.
A progress event's `total` is Fetch's "extract a length" of `Content-Length`, through `FetchHeaderRules.extractedLength(from:)`, and 0 with `lengthComputable` false when there is none.
Beyond the standard, the length is also unknown for a response with a `Content-Encoding`, and once the body outgrows it: the header counts encoded bytes and the events count decoded ones, so `loaded` would pass `total`, which `xhr/progress-events-response-data-gzip.htm` forbids.
The XHR algorithms (states, events, the response types) are binding script, as the `fetch()` classes are; header validity, URL parsing, MIME types, and text decoding come through the host.
A synchronous request goes through `ResourceFetching.fetchSynchronously`, which answers before it returns, and runs the end of the body without `progress` events, as the spec's synchronous branch does.
Rejected: failing a synchronous request as a network error until the fetcher could answer one, which would pass every test that expects a `NetworkError` from a synchronous request for the wrong reason.
Rejected for now: rewriting the charset of an author's `Content-Type` to UTF-8, which needs MIME type serialization with parameter order kept, which `MIMETypeParsing` does not give (#1657).
