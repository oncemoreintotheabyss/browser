# A mapped arguments object is made empty and mapped by the code

The frame's arguments object is made when the frame is pushed, before the parameters' environment exists, so for code flagged `mappedArguments` it is JSHeap's mapped kind with an empty [[ParameterMap]], and the code's `mapArgument` instructions map each index once the parameters are in their slots.
No user code runs in between.
Every other arguments object is unmapped, with the %ThrowTypeError% `callee`, sloppy functions with non-simple parameters included.
