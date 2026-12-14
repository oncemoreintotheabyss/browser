# `Page` state is read-only properties on an `Observable` class-bound protocol, not an `AsyncSequence` of events or a separate state struct

Rejected: event streams (every consumer would rebuild the same state from them) and a value snapshot (loses fine-grained SwiftUI invalidation).
Observation gives SwiftUI per-property tracking for free and works through `any Page`.
