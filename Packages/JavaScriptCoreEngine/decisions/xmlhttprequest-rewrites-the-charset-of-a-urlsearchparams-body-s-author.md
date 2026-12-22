# XMLHttpRequest rewrites the charset of a URLSearchParams body's author Content-Type

`send()` step 4.4 rewrites a non-UTF-8 `charset` of the author's `Content-Type` only for a document or string body, but Blink, Gecko, and WebKit also do it for a `URLSearchParams` body, which is always UTF-8, and web-platform-tests expect it (`xhr/send-usp.any.js`, `xhr/setrequestheader-content-type.htm`; #1734).
The bindings follow the engines.
Rejected: an upstream erratum, since the three engines agree with the tests and the body's bytes are UTF-8 whatever the header says.
