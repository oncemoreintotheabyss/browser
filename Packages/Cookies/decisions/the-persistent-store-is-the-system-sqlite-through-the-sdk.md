# The persistent store is the system SQLite through the SDK's `SQLite3` module, following `BrowserData`'s choice and its reasons (no third-party code, ships with macOS and iOS, one file, numbered `user_version` migrations, a newer database refused)

One table keyed by name, domain, host-only flag, and path (`WITHOUT ROWID`), indexed by domain (retrieval looks up a host and its parent domains) and by expiry-time (expired cookies are removed by range).
WAL journaling; every call is one transaction.
