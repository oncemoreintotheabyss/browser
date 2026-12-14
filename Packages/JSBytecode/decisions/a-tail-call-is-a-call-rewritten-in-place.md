# A tail call is a `call` rewritten in place

When a `return` (or an arrow's concise body) in strict code has no `catch`, `finally`, or iterator to pass and is not in a generator, its value is compiled into a register and, if the last instruction is a `call` into that register, it becomes `tailCall`; a conditional returns from each branch.
That covers every tail position whose call is the last thing evaluated (`a || f()`, `a, f()`, tagged templates, `switch` and labeled bodies) without a second tail-position walk of the tree.
A spread call or the end of an optional chain is not rewritten (#1196).
Rejected: a `tailCall` without a destination, since keeping `call`'s operands and a `return` after it lets the interpreter fall back to an ordinary call.
