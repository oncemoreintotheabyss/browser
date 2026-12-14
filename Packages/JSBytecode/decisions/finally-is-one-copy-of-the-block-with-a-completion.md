# `finally` is one copy of the block with a completion kind and value in two registers

Falling out of the `try`, an exception, and each distinct `break`, `continue`, or `return` that crosses the `finally` set the kind and jump in; after the block a dispatch rethrows, returns, or finishes the jump (through outer `finally` blocks in turn).
Rejected: copying the `finally` block onto every exit path, which multiplies code by the number of exits and nests badly.
