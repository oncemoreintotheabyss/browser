# A module is compiled as an async function body

A Module's code is one `CodeBlock` of kind `script` with the `async` flag: `asyncFunctionStart` first, then the statements, and `asyncFunctionResolve` or `asyncFunctionReject` at the end.
Every module runs this way, with or without top-level `await`, so running one always returns a promise.
ECMA-262 evaluates a module without `await` synchronously (ExecuteModule with no capability), but nothing observable differs: the body still runs to its end before the run returns, and only how an error reaches the embedder changes, as a rejection rather than a throw.
Rejected: a separate synchronous path for modules without `await`, which doubles the code for no visible difference.

The module environment is not made by the code: it is the code's [[Environment]], made by the interpreter before the body runs, from the tables in `CodeBlock.module` (`ModuleDeclarations`).
Every top-level binding, imports included, gets a slot there, so linking can fill import bindings and other modules can point at exports before any of the code runs; `var`s start undefined and top-level functions are made from nested code blocks the tables name (InitializeEnvironment).
Rejected: splitting the code into an instantiation block and a body block, which needs two entry points or a suspension in the middle of one frame.
Rejected: compiling the body as a nested async function the module code calls, which would put the module environment inside a closure where linking could not reach it before evaluation.
`export default` of an expression or an anonymous declaration gets one more slot, for `*default*`, since the analysis makes no binding for it.
