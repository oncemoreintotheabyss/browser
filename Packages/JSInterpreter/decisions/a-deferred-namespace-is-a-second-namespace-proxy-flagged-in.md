# A deferred namespace is a second namespace proxy flagged in its handler

`import defer * as ns` and `import.defer()` give a namespace made the way an eager one is, with its own target (whose @@toStringTag is "Deferred Module") and a handler whose second internal slot says it is deferred.
Each namespace method that looks at an export name checks the flag and evaluates the module first, so the eager and deferred namespaces share every other line.
Rejected: a namespace that becomes the eager one once evaluated; the two objects are distinct in the proposal, and `then` stays symbol-like on the deferred one after evaluation.
The same module imported deferred and eagerly is two ModuleRequests, compared with their phase, so each import entry knows which namespace it binds; the proposal's InnerModuleEvaluation then evaluates the eager one.
