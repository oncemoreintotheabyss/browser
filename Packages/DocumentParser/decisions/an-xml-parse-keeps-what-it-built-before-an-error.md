# An XML parse keeps what it built before an error

`parseXMLDocument` stops at the first well-formedness error, keeps the nodes built before it, and returns the error beside the document.
The HTML Standard leaves the report to the user agent; Chromium and WebKit show the partial tree with an error message, Firefox replaces the document with a `parsererror` element.
Keeping the tree and handing back the error lets the caller do either: a page load can show the error over what parsed, and `DOMParser` can build its `parsererror` document.
Rejected: building the `parsererror` element here, which would fix one presentation for every caller.
