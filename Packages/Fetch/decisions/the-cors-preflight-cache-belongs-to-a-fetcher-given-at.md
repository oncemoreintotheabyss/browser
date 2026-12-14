# The CORS-preflight cache belongs to a `Fetcher`, given at `init`

(#819), in memory, like a browser profile's; a private window gives its own.
Entries are matched by network partition key, byte-serialized origin (`null` when redirect-tainted), and URL, as the standard says.
