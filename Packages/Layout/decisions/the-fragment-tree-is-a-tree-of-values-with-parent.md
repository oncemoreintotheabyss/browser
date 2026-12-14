# The fragment tree is a tree of values with parent-relative rectangles

A fragment holds its children in an array, and its rectangle is relative to its parent's.
Rejected: a flat array with indices, which is what `StyledTree` and the DOM use.
The difference is that a fragment tree is written once and never mutated, never walked upward, and its nodes need no names.
As a tree of values, a subtree is one array reference, so a later incremental layout can reuse an unchanged subtree by copying a pointer; relative rectangles are what make a moved subtree unchanged.
It is also the shape Paint wants (one recursive walk that accumulates an offset) and the shape the compiler can write `Codable` for.
Rejected: absolute rectangles (simpler for Paint by one addition, but every fragment below a moved box changes).
`dump()` prints absolute positions because that is what a person compares with a browser's `getBoundingClientRect()`.
