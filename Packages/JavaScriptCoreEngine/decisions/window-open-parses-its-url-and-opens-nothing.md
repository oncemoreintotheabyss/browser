# window.open() parses its URL and opens nothing

`open()` runs the window open steps as far as parsing the URL against the document's, throwing `SyntaxError` on failure, and then returns null, the answer for a popup the user agent blocked.
A realm here is one document with no browsing context to create, so there is nothing to open; returning null is a result a page must already handle.
Rejected: leaving `open` undefined, which makes `url/failure.html`'s `window.open()` subtests fail with a `TypeError` instead of reaching the URL parser.
Rejected: returning a stand-in `WindowProxy`, which would claim a window that does not exist.
