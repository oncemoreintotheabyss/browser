# An XML document that does not decode or parse still loads, with its error

A well-formedness error or bytes that do not decode do not throw: the loader returns the document, holding what the parser built before the error (nothing, for bytes that did not decode), and `LoadedDocument.xmlError`.
HTML's XML parser leaves a document behind after a fatal error, and browsers show the error in that document's place, so the caller needs both.
Rejected: a `LoadingError` case, which would lose the partial document and treat a page that loaded as one that did not.
Rejected: building an error page here, which is the caller's (a renderer or the app) to show.
