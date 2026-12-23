# Decorators are kept beside the tree's nodes

`JSSyntaxTree.decoratorsByNode` maps a decorated class or class element to its decorator expressions.
Rejected: a `decorators` list in `JSClass`, `methodDefinition`, and `propertyDefinition`, because it makes `JSNode` larger than its 40 bytes for every node of every tree, when almost no class is decorated, and changes every pattern that matches those cases.
Rejected: a `decorated` node wrapping the class or element, because every consumer that looks for a class or an element would have to look through it.
Decorators are a stage 3 proposal that test262 tests, so they are an exception to not parsing proposals.
JSBytecode rejects a decorated class with a compile error until it compiles decorators, so that a decorated class never runs with its decorators ignored.
