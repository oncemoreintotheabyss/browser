# A 421 is fetched once more with `Request.forcesNewConnection`, an internal hint, and that fetch goes over HTTP/1.1

(#1426).
`HTTPNetwork.send` has no parameter for the standard's forceNewConnection, and adding one is a contract change for one status code.
`HTTP1Client` then takes no idle connection; an `https` request skips the shared HTTP/2 and HTTP/3 connections and opens an HTTP/1.1 one, so a server that speaks only HTTP/2 fails the retry.
Rejected for now: opening a second HTTP/2 connection beside the shared one.
