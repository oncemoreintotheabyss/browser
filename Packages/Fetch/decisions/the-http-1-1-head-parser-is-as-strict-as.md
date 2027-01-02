# The HTTP/1.1 head parser is as strict as WPT `fetch/h1-parsing` expects, except for field names and where that contradicts RFC 9112

(#804, #3995).
A response head fails on a bare CR, on CRLF and bare LF mixed (the first line sets which), on a NUL, on whitespace before the first field, and on a line with no colon; it used to replace or skip them, which is how a response is split one way here and another way by a proxy.
A field's name is read as shipping browsers read it, by the owner's choice (#3995): spaces and tabs before its colon are dropped, as RFC 9112 section 5.1 has a proxy do, and a field whose name is still not a token, or is empty, is skipped with the lines that continue it.
A name with its whitespace dropped is that header everywhere, body framing included.
The five tentative cases that expect a network error there are support decisions.
Only HTTP/1.1 responses are read this way: HTTP/2 and HTTP/3 responses, requests, and names set by scripts must be tokens.
Rejected: failing the whole response, which keeps a page that every shipping browser shows from loading.
Kept lenient, as browsers are: bare-LF heads, obsolete folding after the first field, one- and two-digit status codes, a missing reason phrase, and a head ended by the connection closing after a whole line.
Not followed, and upstream errata (#2598): the tentative tests' calling a colon in a reason phrase or after a field's colon an error (a colon is a `VCHAR`), and `SP at <after-num>`, whose response is the same bytes as `SP at <before-reason>`, which must succeed.
Rejected: replacing a bare CR with SP, which RFC 9112 section 2.2 allows, since `lone-cr.window.js` expects a network error.
