# A new ICU IDNA handle is opened for each non-ASCII domain and closed after

Rejected: a shared static handle, which needs `@unchecked Sendable` for a saving that does not show up in the test run.
ASCII domains never reach ICU, because the standard lowercases them and skips Unicode ToASCII.
