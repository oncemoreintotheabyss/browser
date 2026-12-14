# Cloning walks with a loop, not recursion

`clone(_:subtree:)` copies a subtree iteratively.
The standard describes it recursively, but scripts can nest elements far deeper than the stack is (the test clones a chain 200,000 deep).
The same goes for every other walk in this package: none recurses per level of the tree.
