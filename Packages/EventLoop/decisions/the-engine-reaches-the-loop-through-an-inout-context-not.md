# The engine reaches the loop through an `inout` context, not a reference

The interpreter's heap is a noncopyable value passed `inout` (see `Packages/JSHeap/AGENT.md`), and so is `JSRuntime`.
The loop owns the engine and passes it `inout` with the rest of the loop (`EventLoopContext`) `inout` beside it: two stored properties of one struct, so Swift's exclusivity checking proves at compile time that nothing else touches either while script runs.
Rejected: a class the engine holds a reference to (a reference in the runtime that makes it non-`Sendable`, and run-time exclusivity checks on every access); an outbox the loop drains after each call (`setTimeout` must return its ID while script runs).
