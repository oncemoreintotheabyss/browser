# HSTS: `SwiftEngine(cookieStore:hstsStore:)`, another additive initializer in its own file, with both stores required so it never competes with `init(cookieStore:)`

The app owns the store, as it does the cookie store.
This package lists `WebSecurity` to name `HSTSStore`; it already arrived through Fetch.
