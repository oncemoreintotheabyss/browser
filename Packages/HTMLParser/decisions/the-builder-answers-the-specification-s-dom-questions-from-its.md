# The builder answers the specification's DOM questions from its own bookkeeping

"Does the table have a parent" (foster parenting), "is the node in the tree" (adoption agency), and "is the second element on the stack a `body` with a parent" (`<frameset>`) are answered from the parent recorded on the stack of open elements.
That is right unless a script has moved those nodes during parsing.
The checks that only a script can make true are left out: an element that already has a parent when it is inserted, a document that already has an element child, a reference child that has moved.
If scripts ever run during parsing, the fix is a small protocol the consumer implements, not a DOM dependency.
