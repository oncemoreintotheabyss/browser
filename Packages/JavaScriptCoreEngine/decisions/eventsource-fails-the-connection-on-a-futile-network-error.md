# EventSource fails the connection on a futile network error

On a network error, HTML reestablishes an EventSource's connection unless the user agent knows that to be futile, when it may fail the connection instead.
The bindings fail it when the URL is not HTTP(S), which `fetch()` always refuses, and when it is of another origin than the document's, as browsers do for a CORS failure.
`fetch()` rejects every network error with the same `TypeError`, so a cross-origin server that is only down fails too, where a browser might retry.
Rejected: telling a CORS failure from other network errors through a new native seam, which no test needs yet.
