# Cookies: `SwiftEngine(cookieStore:)`, an additive initializer in its own file, builds the default transport with the store

The app owns the store and decides when its session ends.
Rejected: the app building `FetchTransport(fetcher: Fetcher(cookieStore:))` itself (three more package dependencies in the app, and it would reach past the engine into how it fetches), and a store parameter on `init(transport:)` (a transport the caller gives already has its own fetcher).
This package now lists `Cookies` to name the protocol; it already arrived through Fetch.
