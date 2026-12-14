# Run loop state lives in a local struct passed `inout`

The position, the frame's base, and the arrays the instructions index are in `ExecutionState`; the heap is a stored property of the runtime, which the run loop owns `inout`.
Rejected: keeping the current frame in the frame array and reading it on every instruction.
