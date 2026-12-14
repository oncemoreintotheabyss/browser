# Loaded code is a class

`LoadedCode` holds the code block, its constants as heap values, its names as property keys, and the numbers of its nested functions; the run loop's state copies out the arrays it reads on every instruction.
As a struct, every access to it copied every array of the code block (retains and releases): `fib` took 334 ns per call before, 257 after.
