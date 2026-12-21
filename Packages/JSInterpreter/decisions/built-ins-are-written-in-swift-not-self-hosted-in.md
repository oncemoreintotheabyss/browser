# Built-ins are written in Swift, not self-hosted in JavaScript, for now

Decided by the owner on 2026-12-20 (#1904), as of now and open to re-evaluation.
The engine's built-ins (`Array.prototype.map`, `Promise`, iterators, and the rest) are written in Swift.
Rejected for now: self-hosting some of them in JavaScript, as SpiderMonkey and JavaScriptCore do.
Other engines self-host for three reasons: a JIT can inline a JavaScript built-in and the callbacks it calls, JavaScript cannot corrupt memory the way C++ can, and the spec's steps read almost like JavaScript.
Here the first does not apply, since the engine is an interpreter with no JIT, and the second does not, since Swift is already memory-safe.
Against self-hosting: built-ins would run slower in the interpreter than in Swift, they would need protected copies of everything a page can overwrite, and the engine would have to load its own JavaScript before running a page.
Revisit if the engine gains a JIT, or if writing built-ins in Swift becomes the bottleneck.
