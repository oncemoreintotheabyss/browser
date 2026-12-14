# The tree is a flat array with links; its JSON is nested

`StyledTree` stores nodes in one array, each with parent, first child, last child, and next sibling links, and `StyledNodeID` is an index into it.
Rejected: a tree of values (a node holding an array of child nodes).
That is the obvious shape and its `Codable` is free, but every node then costs an array allocation, walking to a parent is impossible without a second structure, and there is no cheap, stable name for a node.
Layout needs that name: each fragment says which styled node it came from, and Paint goes from there to the style in one array read.
The DOM package made the same choice for the same reasons, and `project/PLAN.md` lists class and value graphs as a known performance trap.

The JSON does not mirror the storage.
A flat array with hand-numbered links is miserable to write and easy to get wrong, so the file is nested like the document and identifiers are assigned on reading, in document order.

`StyledNodeID.index` is public, unlike the DOM's row number, because another package's fixtures (Layout's fragment trees) must be able to name a styled node in JSON.
