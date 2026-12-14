# The SQLite store is an actor owning one connection (`SQLiteConnection`, a non-`Sendable` class only the actor touches), opened in SQLite's multi-thread mode (`SQLITE_OPEN_NOMUTEX`), with WAL journaling and foreign keys on

Rejected: a connection pool (one writer is enough for a browser; the actor serializes calls) and closures sent into a database actor (the store's own methods run on the actor instead, so nothing non-`Sendable` crosses an isolation boundary).
