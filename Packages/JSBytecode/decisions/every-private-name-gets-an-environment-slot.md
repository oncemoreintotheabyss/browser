# Every private name gets an environment slot

A private name is a binding of its class's scope, read like any other.
The analysis resolves one from the class's scope rather than from the function using it, so it never marks one captured; nearly every use is in a method or initializer, so the slot is almost always needed anyway.
Rejected: changing the analysis to mark captures for private names (another package, for a register saved in rare classes).
