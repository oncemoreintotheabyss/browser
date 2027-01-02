# A WebSocket takes a request's route, and an HTTP proxy tunnels it

`NetworkFrameworkHTTP.openWebSocket` asks `ProxySettings` for the route of a request to the same server, a `ws` connection counting as `http` and a `wss` one as `https`, and asks a forwarding proxy for a CONNECT tunnel (RFC 6455 section 4.1).
A proxy that cannot be reached, or that refuses the tunnel, fails the connection.
Rejected: connecting directly then, which would show the server the address the proxy is there to hide.
An HTTP proxy often refuses CONNECT to port 80, so some `ws` connections fail behind one; `wss` ones work.
Rejected: RFC 6455's suggested order for several proxies (SOCKS, then HTTPS, then HTTP), as one page's requests and WebSockets would then go different ways.
A PAC script is asked about the `http` or `https` URL, as scripts often test for those two and send anything else directly.
Rejected: leaving the choice to Network.framework, which does not see the proxy settings a caller gives.
`HTTPNetwork`'s default `openWebSocket` uses the system's settings, so that a network that does not open its own cannot go around them either.
