# The app's host is a `@MainActor` class; nothing is `@unchecked Sendable`

The loop and engine are non-`Sendable` values that never leave the main actor: the host class owns the loop, is isolated to the main actor (which makes the class itself `Sendable`), and drives it from a `Task` that inherits that isolation.
It runs at most `taskBatchSize` tasks before yielding, sleeps with `Task.sleep(until:clock: .continuous)` until the next timer or frame, and `wake()` cancels the sleep when work arrives from outside.
Rejected: a `Timer` or `RunLoop` source (Foundation's timers would need `@Sendable` closures hopping back to the main actor), and a dedicated thread (the DOM and the app's views live on the main actor anyway).
