# A document's URL and encoding are strings

DOM stores the URL serialized and the encoding's name, and never parses either, so it stays a leaf.
Code that needs a URL's parts parses the string with WebURL (HTMLElements, for hyperlinks and the base URL).
Rejected: depending on WebURL to hold a URL record, which breaks the leaf; a URL type supplied by the host, whose generic parameter would leak through all of `DOMTree`.
The reads take any node and answer for its node document, which is what base URL resolution asks; the setters, like `setMode`, change only a document.
