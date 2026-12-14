# URLs are parsed in the document's encoding, read from the tree

`href` and the `base` element's `href` are encoding-parsed with the document's encoding name from the DOM, so this package depends on TextEncoding for the encoder that WebURL's `QueryEncoding` wraps.
Rejected: making callers pass a `QueryEncoding` to every getter, when the tree already holds the encoding.
A name TextEncoding does not know parses as UTF-8.
The setters stay UTF-8, as the standard's basic URL parser has no encoding.
No wpt file is ported for it: the `encoding/*-encode-href*.html` files are TextEncoding's rows and `url/percent-encoding.window.js` is WebURL's, so running them here would count them twice.
