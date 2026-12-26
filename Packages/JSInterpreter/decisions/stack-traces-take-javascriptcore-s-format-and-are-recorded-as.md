# Stack traces take JavaScriptCore's format and are recorded as code positions

An error's stack trace is JavaScriptCore's: one `name@url:line:column` line per frame, innermost first, `global code` for a script's top level, and the url the script's key.
Scripts that parse `error.stack` handle both JavaScriptCore's and V8's formats, and JavaScriptCore's is the one Safari, the engine we stand in for on Apple's platforms, gives.
Rejected: V8's `Error: message` heading with `    at name (url:line:column)` lines.
An error records each frame's code number and next instruction in its [[ErrorData]] slots, and the getter turns them into text through the line table, so making an error, which scripts do often to test for features, builds no strings.
A frame's next instruction is saved before a call or `new` reaches a host function, one store per call, so an error a constructor makes knows where it was made.
An error the engine throws from an instruction is marked pending and gets its innermost position when the run loop catches it, so no instruction pays to save its position.
That covers an error a built-in throws too, however the instruction reached the built-in (a call, a getter or setter, a Proxy trap, ToPrimitive's `valueOf`): the run loop catches it in the frame whose instruction it was.
A built-in running between frames records the function itself, and shows as `name@[native code]`, its name read as an own data property so the getter runs no code.
An error constructor leaves itself out of the trace it records, as JavaScriptCore's does; so does any built-in that makes an error through the constructors' path while it is the innermost call, such as `Promise.any`'s AggregateError, a native line short.
Rejected: saving the position before every instruction, which costs the run loop's hottest path.
