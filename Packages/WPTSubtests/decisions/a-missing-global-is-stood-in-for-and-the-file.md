# A missing global is stood in for, and the file runs again from the start

A script that reads a global the stand-in lacks stops with a `ReferenceError`, which would hide every subtest after it.
Rather than list every Web API up front, the counter notes the name, defines it as an object that accepts anything, and starts over in a fresh context, up to 25 times.
Rejected: evaluating scripts inside `with (proxy)`, which breaks strict-mode scripts and the sharing of `let` and `const` between scripts.
