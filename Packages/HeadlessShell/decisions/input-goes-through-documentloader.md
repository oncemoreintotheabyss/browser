# Input goes through `DocumentLoader`

Files and URLs are read or fetched with `response(for:)`; a document is parsed with `document(from:isLocal:)`, which sniffs the encoding, decodes, parses, and reparses if a `meta` changes a tentative encoding; a fragment is decoded with `decode(_:isLocal:)` and parsed into its context here.
Files and standard input are local, so the loader detects UTF-8 in them; standard input's document URL is `about:blank`.
