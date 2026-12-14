# The window's EventTarget methods are its own properties

Listeners live in the binding scripts (a `WeakMap` from target to its list), so any object can be a target and dispatch is JavaScript, as the rest of the bindings are.
The window cannot inherit from `EventTarget.prototype` (its prototype cannot change; see "Named elements are accessors on the global object"), so `addEventListener`, `removeEventListener`, and `dispatchEvent` are copied onto it, and `window instanceof EventTarget` is false.
