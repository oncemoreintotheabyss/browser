# HSTS follows `Cookies`' shape: a public `async` store protocol, an in-memory and an SQLite actor, and the algorithms written once (`HSTSPolicy`) against an internal synchronous `HSTSTable`, so a response's header is checked and applied in one step

The SQLite wrapper is copied from `Cookies` (itself a copy of `BrowserData`'s), with `SQLiteError` made internal so a module importing both packages sees one public `SQLiteError`.
Rejected: depending on `Cookies` for it (an unrelated contract), and a shared SQLite package now (a separate task, for when Storage needs one too; all copies move there then).
