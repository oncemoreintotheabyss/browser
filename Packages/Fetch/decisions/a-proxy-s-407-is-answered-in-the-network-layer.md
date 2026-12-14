# A proxy's 407 is answered in the network layer, not in `httpNetworkOrCacheFetch`

(#542): only the connection knows which proxy a request went through, and `Proxy-Authorization` is for that hop alone, so the entry is kept per `ProxyServer` and the header is added to the bytes on the wire, never to the request's header list.
Fetch's 407 steps say to prompt and fetch again; the provider prompts, and the request goes again on the next connection.
The provider is told when a credential first gets a request through, so the browser saves only credentials that work, in a task of its own, so the response does not wait on a Keychain write (#727).
Rejected: saving whatever the user typed, before the proxy accepts it.
