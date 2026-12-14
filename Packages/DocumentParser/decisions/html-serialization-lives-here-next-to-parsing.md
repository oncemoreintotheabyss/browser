# HTML serialization lives here, next to parsing

It needs template contents, and it is the inverse of what this package does.
It walks with an explicit stack, not the standard's recursion.
Elements that serialize as void and the raw text parents are HTML-namespace checks: the standard's element types are HTML elements.
Scripting is a parameter, false by default, because no document has a browsing context yet; a document parsed with scripting on must be serialized with it on to round-trip its `noscript`.
Rejected: a separate serializer package (one more package for one file).
