# JSParser depends on Infra for Infra's string algorithms

Decided by the owner on 2026-12-20 (#1817): the standalone JavaScript engine's packages may depend on Infra.
ECMA-262's IsStringWellFormedUnicode is Infra's "scalar value string", so JSParser uses Infra's check instead of keeping its own.
Infra is a leaf that imports nothing, so the dependency adds no other package to the engine.
Rejected: a copy of the check in JSParser, which would be a second implementation of one algorithm.
