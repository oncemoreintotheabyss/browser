# HTTP cache: `SwiftEngine(cookieStore:hstsStore:httpCache:)`, a third additive initializer in its own file, taking the protocol from Fetch so this package does not depend on `HTTPCache`; the app picks the store and where it lives

Its test keeps a small fake partition.
