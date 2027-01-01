# `file:` URLs are read with `FileManager`, typed by extension through UniformTypeIdentifiers

, `GET` only, folders and unreadable files a `fileNotFound` network error.
The standard leaves `file:` to the implementation; this is what the loader did before.
Only navigations of a tab, requests with no client, and requests from `file:` documents read them (#4130): a web page's `no-cors` request would otherwise tell it which files the reader has, since an opaque response and a network error differ.
