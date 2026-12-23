# A realm's native functions hold its bindings weakly

The bindings keep the realm's `JSContext`, whose heap keeps each native function's block and its `define` body, so a body that captured the bindings strongly made a cycle no garbage collector sees, and no realm was ever freed (#2304).
Each body that uses the bindings captures them `[unowned self]`, and the block that calls it holds them weakly: a function a script still holds after its realm was freed returns `undefined`.
A detached iframe window's realm is kept by its parent's `ChildWindows` as long as the parent lives, since scripts in the parent may still hold its global object and call its functions.
Rejected: tying a realm's lifetime to its global object through the JavaScript heap (`JSManagedValue` or private data), which would free a detached window once nothing reaches it, but needs the C API's object finalizers; and tearing the functions down when the page drops the realm, which needs a call every caller would have to remember.
