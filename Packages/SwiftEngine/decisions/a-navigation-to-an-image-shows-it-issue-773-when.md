# A navigation to an image shows it (issue 773): when a response parses as an image type and its bytes match one of the types `Images` decodes (`ImageSniffer`), `DocumentFetcher` parses `ImageDocument`'s HTML in its place, an `img` whose `src` is the URL, titled by the URL's last path segment, and the image loads as any other does, fetched a second time

Anything else that is not HTML (SVG, TIFF) is still a download; text came later, see above.
Rejected: drawing the response's bytes directly, which would need a second rendering path beside the document's.
