# Bindings live in registers unless captured

The scope analysis marks a binding captured when another function (or a direct `eval`) uses it; captured bindings get a slot in an environment their scope makes on entry, and everything else is a register of the frame.
A named function expression's own name is the callee register unless captured.
Each scope's environment is kept in a register of its own, so reaching a slot in the same function is one instruction with no walk, an exception needs no environment restored, and leaving a block needs no instruction; a slot of an enclosing function is reached from the callee's [[Environment]] by a parent count fixed at compile time.
Rejected: one environment per function holding every captured binding (block-scoped closures in loops need a fresh environment per iteration anyway), and environments for every scope (most locals are never captured, and a register is far cheaper than a slot).
