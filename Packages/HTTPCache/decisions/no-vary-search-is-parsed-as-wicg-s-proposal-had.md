# `No-Vary-Search` is parsed as WICG's proposal had it, which the pinned tentative web-platform-tests check: `params` may be a boolean, and `except` counts only beside `params` that is true

The IETF draft now takes `params` only as a list and reads `except` alone; revisit when the tests follow it.
Unknown keys are ignored, as the draft says.
A response with it is stored under a primary key without the query (`no-vary-search` before the URL) and keeps its URL in `CacheEntry.url`; a request looks there only when nothing stored for its exact URL matches, and storing one removes what is stored for the exact URL, so an older response cannot shadow it.
An unsafe request removes every such response for the path, whatever the query, which the draft allows.
A 206 with it is stored as if it had none.
Rejected: a primary key without the query for every response (every query of a path in one disk file, and every stored entry's key changes), and the draft's index of the latest `No-Vary-Search` per path (a second structure to keep in step, for a lookup the key already gives).
