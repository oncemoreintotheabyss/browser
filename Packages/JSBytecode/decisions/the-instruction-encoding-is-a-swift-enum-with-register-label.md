# The instruction encoding is a Swift enum with register, label, and table-index payloads of at most 8 bytes (12 bytes per instruction in an array)

Measured in `Packages/JSInterpreter/`'s benchmark, a counting loop over the real heap's register file: an enum switch took 14.4 ns per iteration against 16.2 for fixed-width words (an opcode byte and three 16-bit operands, with numbers in a constant pool), and the enum is checked by the compiler.
Numbers that are not small integers go through the constant pool so no payload needs 8-byte alignment.
