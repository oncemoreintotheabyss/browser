# The HTTP/1.1 head parser is as strict as WPT `fetch/h1-parsing` expects, except where that contradicts RFC 9112

(#804).
A response head fails on a bare CR, on CRLF and bare LF mixed (the first line sets which), on a NUL, on whitespace before the first field, and on a line that is not `token ":" value`; it used to replace or skip them, which is how a response is split one way here and another way by a proxy.
Kept lenient, as browsers are: bare-LF heads, obsolete folding after the first field, one- and two-digit status codes, a missing reason phrase, and a head ended by the connection closing after a whole line.
Not followed, and upstream errata (#2598): the tentative tests' calling a colon in a reason phrase or after a field's colon an error (a colon is a `VCHAR`), and `SP at <after-num>`, whose response is the same bytes as `SP at <before-reason>`, which must succeed.
Rejected: replacing a bare CR with SP, which RFC 9112 section 2.2 allows, since `lone-cr.window.js` expects a network error.
