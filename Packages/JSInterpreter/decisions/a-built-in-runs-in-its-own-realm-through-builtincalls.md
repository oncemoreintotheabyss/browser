# A built-in runs in its own realm through `builtinCalls`

`callHost` pushes the function's [[Realm]] with the frame count, and `currentRealmIndex` answers with it until a call from the built-in pushes a frame.
Rejected: pushing a bytecode frame per host call (frames carry registers and a code block, and every built-in call would pay for them).
