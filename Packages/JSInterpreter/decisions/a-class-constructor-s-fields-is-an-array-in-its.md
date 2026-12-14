# A class constructor's [[Fields]] is an array in its internal slots

`setClassFields` stores the keys and initializer functions in an array, in internal slots of kind `classFields` (a function's callable slots are apart from them), and `initializeFields` reads it from the running constructor (the callee register).
A derived constructor's frame starts with `this` empty; `super()` constructs the constructor's [[Prototype]] with the frame's `new.target`, binds `this`, and runs the fields.
An arrow function copies its enclosing function's [[HomeObject]] when it is made, so `super.x` works inside it.
Rejected: a new heap slot for fields, since the heap would gain a class-specific field for what an array already holds.
Known gap: an arrow function inside a derived constructor captures `this` when it is made, so one made before `super()` sees it unbound.
