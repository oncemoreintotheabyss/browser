# The cache is partitioned inside one `PrivateCache`, by putting the request's `networkPartitionKey` (Fetch: the site of the client's top-level origin) in front of the URL in the primary key

Every lookup, store, freshening, and invalidation reads the key from the request it is given, so `HTTPCachePartition` and the app's wiring do not change, and one size limit covers every partition.
A request with no client (the address bar) is in a partition of its own, keyed by the URL alone, as entries stored before partitioning were; the Fetch standard gives such a request no cache at all, which would leave top-level navigations uncached until navigations have clients.
Rejected: a `PrivateCache` per key behind a new protocol in Fetch (a contract change on both sides and the app, and a size limit per partition).
