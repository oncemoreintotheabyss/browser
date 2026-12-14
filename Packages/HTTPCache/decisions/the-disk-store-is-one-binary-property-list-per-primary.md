# The disk store is one binary property list per primary key

Entries are few per key and small next to their bodies, and `PropertyListEncoder` is in the system.
Past its capacity it removes the files stored longest ago, ordered by modification date for files it finds at start and by its own count after that (two writes in one instant would tie on dates).
Rejected: SQLite (more machinery than a key-value folder needs here) and one file per entry (a key's `Vary` variants would need an index).
A body is coded as `Data` (`CacheEntry+Coding`): coded as the `[UInt8]` it is, it was a number per byte, and reading a 1 MB page back took 3.2 s (#763).
Files written before that fail to decode and are replaced, as any unreadable file is.
