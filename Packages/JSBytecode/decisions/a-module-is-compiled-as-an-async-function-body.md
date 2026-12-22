# A module is compiled as an async function body

A Module's code is one `CodeBlock` of kind `script` with the `async` flag: `asyncFunctionStart` first, its top-level bindings in its own environment, and `asyncFunctionResolve` or `asyncFunctionReject` at the end.
Every module runs this way, with or without top-level `await`, so running one always returns a promise.
ECMA-262 evaluates a module without `await` synchronously (ExecuteModule with no capability), but nothing observable differs: the body still runs to its end before `runModule` returns, and only how an error reaches the embedder changes, as a rejection rather than a throw.
Rejected: a separate synchronous path for modules without `await`, which doubles the code for no visible difference.
Rejected: compiling the body as a nested async function the module code calls, which would put the module environment inside a closure where linking (#881) could not reach it before evaluation.
When imports and exports arrive (#880, #881), InitializeEnvironment's bindings must exist before the body runs, so this block will likely split into an instantiation part and the async body.
