# Generated Unicode data is in resource files, not Swift source

The tables (about 3,500 lines) would break the 400-line file limit as Swift literals, or need many split files.
They are plain text read once through `Bundle.module`.
Rejected: one Swift file per few hundred entries (noise in every diff); compressing them into string literals (unreadable).
