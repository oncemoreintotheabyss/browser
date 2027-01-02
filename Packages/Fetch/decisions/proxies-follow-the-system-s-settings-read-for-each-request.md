# Proxies follow the system's settings, read for each request, and route per endpoint

CONNECT and SOCKS through Network.framework's `ProxyConfiguration` on the connection's privacy context, and a plain HTTP forward proxy by connecting to it and sending absolute-form targets (Network.framework has no forward proxy for raw connections).
The transport says whether it goes to a forward proxy (`HTTP1Transport.isForwardProxy`), so the HTTP/1.1 client needs no proxy logic of its own; the pool keys connections by endpoint, as the route is a function of the endpoint.
Only the routing is tested (fixtures in `Tests/Fixtures/Proxies/`, the dictionary's shape); the connections through a real proxy were not tried, as there is none here.
A WebSocket's tunnel is the exception: `WebSocketProxyTests` opens one through a small proxy on loopback (#4254).
Network.framework uses no proxy for this machine's own addresses, whatever the settings say; every other host and address goes to the proxy.
Rejected: `URLSession` for its proxy support, for the reasons the HTTP layer gives.
A PAC script runs in CFNetwork (`CFNetworkCopyProxiesForAutoConfigurationScript`), which has the PAC functions (`dnsDomainIs`, `shExpMatch`, and the rest); it is handed the scheme, host, and port only, as browsers hand it for `https`, and its first answer this client can use is the route.
The script itself is fetched with an ephemeral `URLSession` with no proxy, as it is plain configuration, not page content.
Rejected: `CFNetworkExecuteProxyAutoConfigurationURL`, which needs a run loop, and a JavaScript engine of our own for PAC (Fetch must not depend on one).
