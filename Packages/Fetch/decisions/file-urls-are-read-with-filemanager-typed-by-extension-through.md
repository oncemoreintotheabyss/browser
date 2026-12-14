# `file:` URLs are read with `FileManager`, typed by extension through UniformTypeIdentifiers

, `GET` only, folders and unreadable files a `fileNotFound` network error.
The standard leaves `file:` to the implementation; this is what the loader did before.
