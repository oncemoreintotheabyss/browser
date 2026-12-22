# A module namespace is a heap proxy whose hidden handler names its exports

A module namespace exotic object is one of JSHeap's proxies.
Its handler is an object no script can reach, with `InternalSlotKind.moduleNamespace` slots (the module's number and its export names in code unit order) and, for each export name, a property holding the import cell of the binding it resolves to.
Each of the proxy's internal methods in the interpreter first asks whether the handler is a namespace's, and if so runs the namespace's own method (ECMA-262 section 10.4.6) instead of looking up a trap.
Its target is a non-extensible object with no prototype that holds @@toStringTag and answers the symbol-keyed methods.
The heap's own walks already stop at a proxy and hand it to the interpreter, so a namespace on a prototype chain needs nothing more.
Rejected: a new `ObjectKind` in JSHeap, which changes JSHeap's contract and every exhaustive switch over kinds for one exotic object the interpreter can already dispatch.
Rejected: an ordinary object with accessor properties, which would show accessors where the specification shows writable data properties.
If JSHeap grows a way for the interpreter to own an object's internal methods, the namespace should move to it.
