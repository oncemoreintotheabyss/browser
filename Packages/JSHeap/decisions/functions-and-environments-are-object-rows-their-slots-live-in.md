# Functions and environments are object rows; their slots live in a side table

A function object of any kind is an object row (so it has properties, a shape, and a prototype like any other) whose `callable` field names its internal slots in a side table: `FunctionSlots`, `BoundFunctionSlots`, or `HostFunctionSlots`.
The heap does not know what `code`, `realm`, or a host function number mean: the interpreter owns compiled code and realms, and keeps tables they index.
A host function is a number, not a Swift closure, so the heap stays plain data and `Sendable`, and so the closures (which take the heap `inout`) never live inside it.
Rejected: a closure per host function stored in the heap (a reference type in every function row, and a heap that cannot be `Sendable`).

An environment is an object row too, of kind `environment`: its parent in the prototype field, its slots in the inline slots and the overflow array, no shape.
The collector already traces exactly that, so environments cost no new arena, no new sweep, and no new value tag.
It is never a language value; the interpreter is the only code that can name one.
Rejected: a separate arena of environment rows each holding a Swift array (an allocation and a reference count per environment, measured as 6.6 times slower to allocate than inline slots in the object-storage table); a separate arena with inline slots (the same layout as an object row, duplicated).
The interpreter's measurements of closures are in its own `AGENT.md`.

The arrow function's `this` and `new.target` are slots of the function (`lexicalThis`, `lexicalNewTarget`) rather than bindings in an environment, so an arrow function that uses `this` needs no environment at all.
A derived class constructor's `this` changes after `super()`; when classes come, arrows inside one must read it from an environment instead.
