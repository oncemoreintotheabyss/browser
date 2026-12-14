# Expected encodings in web-platform-tests pages are read from the pages themselves where they say it in markup

The charset reftests' `<link rel>` and the xmldecl tests' `div` classes are upstream's data; reading them with this package's own parser avoids hand-copying 100 expectations.
Scripted tests are ported by hand to JSON (written once by a throwaway Ruby script from upstream's assertions, then checked by hand; the JSON is the source of truth).
Rejected: copying the pages into fixtures (the suite is pinned and fetched, so a copy only rots).
