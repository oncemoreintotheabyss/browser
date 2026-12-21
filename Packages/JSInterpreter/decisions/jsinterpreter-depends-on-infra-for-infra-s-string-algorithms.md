# JSInterpreter depends on Infra for Infra's string algorithms

Decided by the owner on 2026-12-20 (#1818): the standalone JavaScript engine's packages may depend on Infra, as JSParser does.
`String.prototype.isWellFormed` is Infra's scalar value string check, and `toWellFormed` is Infra's convert to a scalar value string, so JSInterpreter uses Infra's instead of keeping its own.
Infra is a leaf that imports nothing, so the dependency adds no other package to the engine.
The case conversions and `normalize` keep `wellFormedSegments(_:)`, since they keep lone surrogates rather than replace them.
Rejected: a copy of the check in JSInterpreter, which would be a second implementation of one algorithm.
