# Scheme-less text is an address only when it starts with something shaped like a host: it contains a dot, has a port, is an IP literal, or is `localhost`

Everything else, including a single word, is a search.
Empty text is neither: it loads nothing, and the field keeps the focus.
Before this a single word such as `swift` was loaded as `https://swift`.
Rejected: resolving the name first to see whether it exists (slow, and leaks every search term to DNS).
To reach a single-label intranet host, type the scheme (`http://intranet/`) or a port.
