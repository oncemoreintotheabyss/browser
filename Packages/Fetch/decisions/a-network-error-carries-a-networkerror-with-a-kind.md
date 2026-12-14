# A network error carries a `NetworkError` with a kind

The standard's network error has no reason, but a browser's error page and SwiftEngine's `NavigationFailure` need one (host not found, timed out, TLS, no network).
It rides on `Response.networkError` and is what `HTTPNetwork.send` throws.
