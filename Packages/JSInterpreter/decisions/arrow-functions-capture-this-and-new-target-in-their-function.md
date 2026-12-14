# Arrow functions capture `this` and `new.target` in their function object

The heap's `FunctionSlots` has `lexicalThis` and `lexicalNewTarget`, set when the arrow is made, and the frame of an arrow starts with them in register 1 and as its `new.target`.
Classes will need derived constructors' arrows to read `this` after `super()`, from an environment instead.
