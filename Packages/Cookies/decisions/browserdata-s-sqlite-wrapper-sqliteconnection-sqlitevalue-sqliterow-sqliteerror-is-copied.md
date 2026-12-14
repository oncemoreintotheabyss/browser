# `BrowserData`'s SQLite wrapper (`SQLiteConnection`, `SQLiteValue`, `SQLiteRow`, `SQLiteError`) is copied, trimmed to text, integer, and real columns, not shared

It is internal to `BrowserData`, so sharing means changing that package's contract in a separate PR, and depending on `BrowserData` would tie the network stack to the browser's history and bookmarks package.
The copy is about 200 lines that rarely change.
Rejected: making `BrowserData`'s wrapper public (another package's contract), and a new shared `SQLite` package now (a separate task; worth doing when Storage, P4, needs SQLite too, at which point both copies should move into it).
