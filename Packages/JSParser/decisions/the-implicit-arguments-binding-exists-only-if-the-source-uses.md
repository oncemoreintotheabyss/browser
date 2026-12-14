# The implicit `arguments` binding exists only if the source uses the identifier `arguments`

A binding needs a `JSNameID`, and the analysis does not add names to the tree.
`needsArgumentsObject` is still set for a function with a direct `eval`, so nothing is lost.
