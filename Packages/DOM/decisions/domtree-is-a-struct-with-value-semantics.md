# `DOMTree` is a struct with value semantics

Chosen: `DOMTree` is a `Sendable` struct whose storage is a few arrays.
Mutating it needs exclusive access, which the compiler checks.
Copying it is cheap until one of the copies is mutated, so style or layout can be handed a snapshot to read on another thread while the original keeps changing.

Rejected: a `final class` owning the same arrays.
It would need to be isolated to an actor or marked unchecked to cross threads, and would give readers no stable snapshot.
