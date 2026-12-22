# A sloppy direct eval's vars in a function live in an object asked like a with

Sloppy direct eval code adds its `var`s and functions to its caller's variable environment at run time, and they can be deleted.
The function's variable scope gets one more environment slot holding an eval variables object, a plain object with no prototype that the interpreter makes the first time eval code declares a name the function does not.
A reference that passes that scope is compiled the way one that passes a `with` is: the object is asked for the name (`resolveWithBinding`), and the static binding or the global is the fallback; `delete` deletes its property.
The difference from a `with` is that a function found there is called with `this` undefined.
A name the function already declares stays its ordinary binding, so code that never meets an eval-declared name pays only the check.
Rejected: environments that hold names, which every lookup would pay for; and recompiling the caller after an eval, which needs code that can be replaced while it runs.
