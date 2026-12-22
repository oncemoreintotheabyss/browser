# Arrow functions capture `this` and `new.target` in their function object

The heap's `FunctionSlots` has `lexicalThis` and `lexicalNewTarget`, set when the arrow is made, and the frame of an arrow starts with them in register 1 and as its `new.target`.
In a derived class's constructor, `this` may be bound by `super()` after an arrow is made, or by `super()` inside the arrow, so a copy is not enough.
There, an arrow or direct eval code that uses `this` (JSBytecode's `sharesThis`) is made with a cell as its `lexicalThis`: two environment slots, `this` and the constructor, kept in the constructor's `thisCellRegister` (`Run/ThisCells.swift`).
`super()` writes the cell and register 1 of every frame on the stack that shares it, so every read of `this` stays a register read.
Rejected: placing `this` in an environment slot that every read goes through, as the specification's function environment does; it changes every `this` in such a constructor into a slot read and needs the compiler to place a binding the scope analysis does not have.
Rejected: a cell made only in the frame, with no register; the collector would not see it once no arrow kept it alive.
