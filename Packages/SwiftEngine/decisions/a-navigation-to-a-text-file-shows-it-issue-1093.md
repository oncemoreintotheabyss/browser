# A navigation to a text file shows it (issue 1093): `DocumentFetcher.resource(at:)` turns on DocumentLoader's `loadsTextDocuments`, so `text/plain`, `text/css`, `text/vtt`, JavaScript, and JSON become a document whose body is one `pre`

An attachment `Content-Disposition` is still a download, whatever the type, since it is checked before parsing; a download link still saves whatever it names.
Everything else that is not HTML or a decodable image is a download.
Long lines wrap, as in Chromium and Firefox (#1263).
`TextFilePlace` pads the document's `body` so the text starts below the title bar and off the sides, and still scrolls under the title bar (#3107).
The padding is a style sheet added at render time, not part of the document: DocumentLoader knows nothing of windows, and the title bar's height can change while the file is showing.
Rejected: starting the page scrolled up by that much, which needs a scroll position above the document's top.
