# Only `text/html` is parsed as HTML

Anything else is `LoadingError.unsupportedMIMEType`, rather than parsed as HTML, except text files when `loadsTextDocuments` is on: Fetch's note on "extract a MIME type" says to treat a wrong essence as fatal, and plain text and XML documents have their own loaders in the standard.
