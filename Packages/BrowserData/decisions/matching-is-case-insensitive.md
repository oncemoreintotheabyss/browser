# Matching is case-insensitive

SQLite's `LIKE` and the trigram tokenizer fold case differently outside ASCII; the in-memory store uses Swift's `lowercased()`.
They agree for ASCII, which is what the tests cover.
