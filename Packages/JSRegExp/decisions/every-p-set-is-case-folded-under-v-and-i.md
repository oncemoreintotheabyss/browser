# Every `\p{...}` set is case folded under `v` and `i`, including `\p{Lu}`

The specification's CompileToCharSet applies MaybeSimpleCaseFolding to `\p{name=value}` and to a lone binary property, but its branch for a lone General_Category value returns without it.
That looks like an oversight (the two spellings of one category would differ inside a complement or a set operation), no test262 test tells them apart, and the tree does not record the spelling.
Revisit if the specification or test262 says otherwise.
