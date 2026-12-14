# Schema changes are numbered migrations (`SQLiteSchema.migrations`), counted in SQLite's `user_version` and run in one transaction when the store opens

A shipped migration never changes.
A database from a newer version (a higher `user_version`) is refused rather than opened, so an older build cannot damage it.
