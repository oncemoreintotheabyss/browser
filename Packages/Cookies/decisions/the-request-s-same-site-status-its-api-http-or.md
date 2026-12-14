# The request's same-site status, its API (HTTP or non-HTTP), its method, and whether it is a top-level navigation are given by the caller in `CookieRequest`

Computing "site for cookies" (5.2) needs documents, navigables, and workers, which this package does not have.
"The target browsing context ... is the active browsing context or a top-level traversable" in 5.8.3 is read as "the request is a top-level navigation".
