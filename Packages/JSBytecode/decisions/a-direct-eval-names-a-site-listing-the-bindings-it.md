# A direct `eval` names a site listing the bindings it can see

A call written `eval(...)` compiles to `directEval`, which names a `DirectEvalSite`: the register holding the innermost environment at the call, and every binding on that environment chain by name, slot, and kind.
The analysis already treats everything a direct `eval` could see as captured, so every such binding is in a slot, and eval code compiled later against the site reaches them with ordinary `getSlot` and `setSlot`.
Rejected: keeping the caller's syntax tree and analysis alive for the eval code to resolve names against, which would tie loaded code to the parser's data; and looking names up in environments at run time, which would need names in every environment.
A call with a spread argument (`eval(...args)`) compiles to `directEvalWithSpread`, which names a site the same way and takes its arguments in an array, as `callWithSpread` does.
