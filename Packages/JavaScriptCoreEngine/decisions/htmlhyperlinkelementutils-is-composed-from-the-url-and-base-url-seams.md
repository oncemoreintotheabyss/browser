# HTMLHyperlinkElementUtils is composed from the URL and base URL seams

`HTMLHyperlinkElementUtils.js` parses an `a` or `area` element's `href` against its node's base URL with the host's `URLParsing` on each read, and sets a part of the URL with the `URL` interface's setter through the same seam, then writes the URL back to `href`.
The URL parser, the setters, and the document base URL each stay one implementation, behind the seams `URL`, `Location`, and the other elements already use; what is left in the bindings is the mixin's own steps: a null URL, which setters return early for, and updating `href`.
Rejected: a new seam over HTMLElements' `HTMLHyperlinkElementUtils`, which would be a contract change for those few steps, while every other URL the bindings read still goes through `URLParsing`.
The URL is parsed as UTF-8, not in the document's encoding as HTML's "encoding-parse a URL" says, since `URLParsing` takes no encoding (#3317).
