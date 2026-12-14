# A temporal dead zone check is elided when the reference is in the same function as the binding, starts after the binding's declaration ends, and the binding is not in a `switch`

Straight-line code in one function cannot reach a statement of a block without running the declarations before it in that block, and a loop starts the block over; a `switch` can jump past a declaration to a later case, and another function can run at any time.
The declaration's end is the declarator's (so `let x = x` is checked), the class's, or for a `for-in`/`for-of` head the end of the right-hand side.
Parameters of a list with defaults or patterns follow the same rule, each initialized at the end of its element.
Only bindings with a checked reference are set to empty on entry.
A closure that reads a `let` declared before the closure was made still checks: proving that needs to know the closure cannot run earlier, which is a later optimization.
