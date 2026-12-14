# The HTTP cache is a protocol here, `HTTPCachePartition`, and a package of its own, `HTTPCache`, that implements it

The split follows the specifications: what the Fetch standard says about the cache (when to look, the cache modes, adding `If-None-Match` and `If-Modified-Since`, using a 304, invalidating after an unsafe method) is in `Fetcher`; what RFC 9111 says (what may be stored, `Vary`, freshness, `Age`, how a 304 updates a stored response, what invalidation removes) is in the partition.
Fetch does not depend on the cache; the cache depends on Fetch's types.
"force-cache" and "only-if-cached" use a stored response whatever its staleness: the standard adds validators only when the mode is neither, and otherwise uses the stored response.
"no-store" neither looks nor stores.
"reload" stores without looking.
Rejected: the cache inside Fetch (a second large subject in one package, and RFC 9111's tests are their own suite), and the cache as an `HTTPNetwork` wrapper (it would not see cache modes, and conditional requests would happen below the cookie and content-coding steps).
