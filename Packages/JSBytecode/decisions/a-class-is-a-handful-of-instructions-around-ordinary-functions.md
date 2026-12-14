# A class is a handful of instructions around ordinary functions

`createClass` makes the prototype and the constructor from the superclass (ClassDefinitionEvaluation steps 5 to 18); methods and accessors are closures defined with `defineClassMethod`, which sets [[HomeObject]].
Each field initializer and static block is a method of its own, compiled from the element's `classField` or `staticBlock` scope, which the analysis already treats as a function boundary; instance fields become an array of keys and initializers that `setClassFields` stores on the constructor and `initializeFields` runs, and static elements run in order once the class's own name is bound.
A derived constructor's `this` starts empty, so reading it before `super()` is a temporal dead zone check like any other.
A default constructor is a three-instruction code block; a derived one receives its arguments as a rest array and passes them to `super` without the array iterator, as the specification requires.
Rejected: a class instruction that does everything (one opcode with a variable number of operands, and nothing to reuse for object literal methods).
