# The implicit `arguments` binding exists only if the source uses the identifier `arguments`

A binding needs a `JSNameID`, and the analysis does not add names to the tree.
The exception is a function with a direct `eval`, whose code may use the arguments object though the source never names it: it gets the binding under the name `arguments` the parser interns before reading the source, which is the first entry of `names` with that text.
