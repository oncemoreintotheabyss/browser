# Text documents are opt-in, `loadsTextDocuments`

(issue 993).
With it on, a computed MIME type HTML loads as text (JavaScript, JSON, `text/css`, `text/plain`, `text/vtt`) becomes `parsePlainTextDocument`'s `pre` document; off, the default, it is still `unsupportedMIMEType`, which HeadlessShell and the Swift engine's downloads rely on until they adopt it (issue 1093).
The text is decoded with the encoding sniffing algorithm minus the prescan: a `meta` in a text file is text.
Rejected: on by default (it changes what two other packages do in a DocumentLoader pull request); a `charset` only, with no UTF-8 detection for local files (every local UTF-8 text file would read as windows-1252).
The document's content type is the MIME type's essence, without parameters, as `document.contentType` reports it in browsers (issue 1163).
