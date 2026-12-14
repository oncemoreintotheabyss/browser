# The in-memory store is an actor too, not a `@MainActor` class, so it behaves like the real store under concurrency and other packages' tests exercise the same `await` points
