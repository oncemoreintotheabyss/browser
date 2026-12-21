# A URL pattern crosses the seam compiled, and the engine keeps it

`URLPatternCompiling.compile(_:baseURL:ignoreCase:)` gives the engine a `CompiledURLPattern`, which its `URLPattern` object keeps and asks for its pattern strings and matches (#1277).
A pattern is its parsed parts and generated regular expressions, which are the implementation's; compiling once is what the constructor does, and each `test()` and `exec()` then only matches.
Rejected: the engine keeping the constructor's arguments and handing them back with every call, which would compile the pattern again for each match.
Inputs and results cross as plain data (`URLPatternInput`, `URLPatternMatch`), converted from and to script values by the engine, as `URLParsing`'s do.
The proposed `compareComponent()` and `generate()` (#1977) are asked of a compiled pattern too: `compareComponent(_:with:)` takes the other pattern as the same compiler made it, which the implementation casts back to its own type.
Rejected: putting `compareComponent` on `URLPatternCompiling` beside `compile`, which would need the same cast with nothing gained.
