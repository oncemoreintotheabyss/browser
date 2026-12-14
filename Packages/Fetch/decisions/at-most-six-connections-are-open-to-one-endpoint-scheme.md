# At most six connections are open to one endpoint (scheme, host, port), in use or idle, as browsers do; the pool keeps the count, the idle connections, and the queue of waiting requests under one lock

A request that needs a new connection waits, first come first served, until one closes; cancelling its task ends the wait with a `cancelled` network error.
A connection whose response is done while requests wait is closed rather than kept idle, so its slot passes on at once; a request that needs a new connection when every slot is idle (a `POST`) closes the oldest idle one.
A connection gives its slot back the first time it is closed, however that happens (`PooledTransport`).
Rejected: handing a finished connection straight to a waiting request (only an idempotent one could take it, and the waiter may need a new one anyway), and a limit per host across schemes and ports (Chromium and Firefox count per scheme, host, and port, as the pool already keys).
