# Getters and setters are handed back, not called

`get` returns `.callGetter(getter, receiver:)` where OrdinaryGet would call a getter, and `set` returns `.callSetter(setter, receiver:)` where OrdinarySetWithOwnDescriptor would call a setter (the interpreter then treats [[Set]] as true).
This package never runs user code, so it cannot hold a value across a safepoint by accident.
Rejected: a callback protocol for calling functions.
It would let user code run inside an internal method, in the middle of the heap's own bookkeeping.
