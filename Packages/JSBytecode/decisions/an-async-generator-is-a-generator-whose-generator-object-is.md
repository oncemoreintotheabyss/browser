# An async generator is a generator whose generator object is also its `await` record

It reuses the generator's and the async function's instructions: `generatorStart` makes an async generator for code with the `async` flag, `await` suspends the generator, and `asyncFunctionResolve` and `asyncFunctionReject` end the body (completing requests rather than settling a promise).
The handler that turns a throw into the body's completion starts after `generatorStart`, since errors in declaration instantiation throw from the call.
`yield` awaits its operand first, and a `return(v)` resumption and `return v` await their value, in bytecode.
Rejected: instructions of its own, which would duplicate four whose operands are the same; the interpreter tells the two apart by the object in the record register.
