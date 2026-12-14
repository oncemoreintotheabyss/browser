# A mapped arguments object's parameters live in environment slots

In a sloppy mode function with simple parameters that needs its arguments object, every parameter gets a slot, and `mapArgument` maps each index to one after the parameters are copied in; the flag `mappedArguments` tells the interpreter to make the mapped kind.
Rejected: mapping indices to registers, since the object can outlive the frame.
The cost is a slot read for each parameter use in such functions.
