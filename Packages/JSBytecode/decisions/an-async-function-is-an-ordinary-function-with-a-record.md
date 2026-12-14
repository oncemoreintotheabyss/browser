# An async function is an ordinary function with a record, `await`, and a handler around all of it

`asyncFunctionStart` comes first, before declaration instantiation, so a throw from a parameter default rejects the promise; one exception handler covering everything after it rejects with what was thrown, and every return resolves through `asyncFunctionResolve` after `finally` blocks run.
`await` compiles its resumption like `yield`, with no return mode.
An async function never makes a tail call.
Rejected: a separate function kind per async form (arrows and methods keep their kind and carry the `async` flag), and `await` as a `yield` in a generator wrapper, which would need a driver in the interpreter for each await.
