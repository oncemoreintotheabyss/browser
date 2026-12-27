# A function's source text is a range of the shared source

Each `CodeBlock` carries a `SourceText`: the UTF-16 code units of the whole source it was compiled from, and the range of them that is the function's [[SourceText]].
Every code block compiled from one source holds the same array, which Swift shares rather than copies, so a script with many functions keeps one copy of its text.
The range is in UTF-16, converted from the tree's UTF-8 offsets at compile time, because the interpreter's strings are UTF-16 and Function.prototype.toString then copies a slice.
Two source texts are equal, and hash, by their text alone, so code blocks compare as before.
The range comes from the tree, not a second scan: a function's own node, a method's enclosing `methodDefinition` or `property` (whose range JSParser starts at the MethodDefinition), and for a class constructor, explicit or default, the class node.
Rejected: a `String` copy per function, which costs memory for every nested function's text again inside its parent's; and UTF-8 offsets left for the interpreter to convert, which would need the source's line table there.
