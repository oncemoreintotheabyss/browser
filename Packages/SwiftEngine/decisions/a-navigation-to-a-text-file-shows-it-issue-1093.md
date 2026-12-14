# A navigation to a text file shows it (issue 1093): `DocumentFetcher.resource(at:)` turns on DocumentLoader's `loadsTextDocuments`, so `text/plain`, `text/css`, `text/vtt`, JavaScript, and JSON become a document whose body is one `pre`

An attachment `Content-Disposition` is still a download, whatever the type, since it is checked before parsing; a download link still saves whatever it names.
Everything else that is not HTML or a decodable image is a download.
Long lines are not wrapped: the `pre` has the user agent sheet's `white-space: pre`, where Chromium and Firefox wrap them (#1263).
