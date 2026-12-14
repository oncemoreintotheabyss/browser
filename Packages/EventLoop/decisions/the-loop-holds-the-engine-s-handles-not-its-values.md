# The loop holds the engine's handles, not its values

A callback or job is the engine's associated type, which the interpreter makes a persistent root or a table index, so the loop never holds a `JSValue` across a safepoint and the engine still collects only where it chooses.
The loop calls `release(_:)` when it drops a callback.
