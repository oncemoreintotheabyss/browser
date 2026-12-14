# Register-based, not stack-based

The same loop took 5 register instructions and 14.4 ns per iteration against 13 stack instructions and 26.6 ns.
A Swift switch dispatch, a bounds check, and a write to the register file cost about the same per instruction either way, so fewer instructions win; a stack machine's shorter encodings matter less when instructions are a fixed-size enum anyway.
Rejected: a stack machine, which is simpler to compile to but leaves the interpreter executing twice as many instructions.
