# `--html` reads the file through DocumentLoader, without a transport

`DocumentLoader.document(from:isLocal:)` with the file's bytes, no `Content-Type`, and `isLocal: true`: the same encoding sniffing a browser applies to a local file, synchronously, so `PagePipeline` stays a set of plain functions.
Rejected: `DocumentParser` with the bytes decoded as UTF-8 (skips sniffing, so a `windows-1252` page would read wrongly), and `DocumentLoader.load` (async, for one file read).
