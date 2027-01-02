# The clock waits for a WebSocket connection, and only briefly for a quiet one

(#4230).
While a fetch waits, its answer is certain, so the virtual clock can stop until it comes.
A WebSocket connection is like that only while it opens or closes: an open one may never say another word, and nothing but real time tells a slow server from a quiet one.
So the clock stops while a connection opens or closes, and for three seconds of real time once all are open and quiet (`WatchedWebSockets.quietLimit`).
Timers already due fire meanwhile, and one a few milliseconds off races the connection as it races a fetch.
All the run's waits for its connections are limited together (`waitLimit`): a limit for each wait would let a server that never stops sending hold the clock, and the harness's timeout, for ever.
Only time spent waiting counts towards the limits, not the page's own, so a loaded Mac does not use them up.
Rejected: not stopping the clock for an open connection; every answer to a message would then lose to the harness's timeout.
Rejected: holding each event in a queue of the run's own, as `PageFetches` holds answers; the engine already queues a task for each, as `WebSocketConnecting` asks.
`run` had a `webSockets` parameter before (#3283), which #4091 removed: its one caller, WebSecurity, answered for a document's policies, and `DocumentPolicies.setServices(of:)` gives every document such an answer of its own.
This one is the page's network, as `fetcher` is, and the policies' still replaces it: a page run to test its policies connects to nothing, and its connections fail before `connect` returns, so there is nothing to wait for.
