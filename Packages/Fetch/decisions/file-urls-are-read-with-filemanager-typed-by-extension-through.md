# `file:` URLs are read with `FileManager`, typed by extension through UniformTypeIdentifiers

, `GET` only, folders and unreadable files a `fileNotFound` network error.
The standard leaves `file:` to the implementation; this is what the loader did before.
Only a request from a `file:` document (or a srcdoc document inside one), or the browser's own navigation of a tab, reads them (#4130).
A web page would otherwise run a local script, apply a local stylesheet, and tell a file that exists from one that does not, since an opaque response and a network error differ.
Everything else is refused, a request with no client included, so that a caller that forgets its client fails closed.
A `data:`, `blob:`, or `about:` document is refused even when a `file:` page made it, since its URL does not say who did.
