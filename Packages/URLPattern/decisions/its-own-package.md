# Its own package

(issue 1351, moved from WebURL), so it can run its regular expressions in JSRegExp without every consumer of WebURL building a regular expression engine.
Canonicalization runs WebURL's basic URL parser with a state override on a dummy URL (hostname, port, path start, opaque path, query, fragment states) through WebURL's public `URLComponentCanonicalizer`, which reports the parser's failures, as the public setters by design do not.
