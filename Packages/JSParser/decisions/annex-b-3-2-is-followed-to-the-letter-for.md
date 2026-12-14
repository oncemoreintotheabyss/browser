# Annex B.3.2 is followed to the letter for a function declared twice in one block

`{ function f() {} function f() {} }` gets no `var f`, since replacing either with `var f` would be an early error.
Engines hoist it anyway.
Rejected: copying engine behavior without a test262 test that settles it; revisit when the runtime tests run.
