# Bindings reach the page through a host that is lent the tree

A binding called from a script must read and change the tree the page has, but `DocumentTree` is a value and the parser holds it `inout` while a script runs.
`DocumentHost` is a `@MainActor` class the realm keeps; `PageScriptRunner` swaps the tree into it for each script and back out (`lending(_:_:)`), so nothing copies the nodes.
Selectors and computed style are protocols the page implements with the engines it styles with, so neither this package nor a script engine depends on `Selectors` or `Style`.
The seam now depends on `DOM` and `DocumentParser`, as issue 420's design note expected; it still names no type of either script engine.
Rejected: a protocol per DOM operation (hundreds of methods, all of them already `DOMTree`'s), and bindings that keep their own copy of the tree.
