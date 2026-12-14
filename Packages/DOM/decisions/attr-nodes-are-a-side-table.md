# Attr nodes are a side table

Chosen: an `Attr` node is an `AttributeNodeID`, an index into a side array of records (owner element or nil, node document, the attribute).
Elements keep storing plain `Attribute` values in the slots; a record is made only when a script asks for an attribute as a node (`attributeNode(_:of:)`, `attributeNode(at:of:)`, `createAttribute`), and a dictionary from element to its attached `Attr` nodes makes the next ask return the same one.
While attached, a record's value and prefix are read from the element's slot, so `setAttribute`, `getAttribute`, the parser, and matching never look at the side table.
Removing an attribute by any path, and freeing an element in `reclaim(keeping:)`, detaches its `Attr` node, copying the value into the record.
The common paths pay one test of an empty dictionary on removal.

Rejected: a `.attribute` case of `NodeKind` with a row per `Attr`.
Adding a case to a public enum breaks every exhaustive `switch` over it in Style and Selectors, and an `Attr` is never in a tree, so every tree read would have to expect one.
Rejected: making the `Attr` identity (element, namespace, local name) in the bindings, as the older decision below suggested: `setAttributeNode` moves one `Attr` between elements and a removed `Attr` keeps its value, which needs state here.

Added `DOMError.inUseAttribute`.
No package outside DOM switches over `DOMError`.

Not yet: `Attr` records are never freed, and `reclaim(keeping:)` does not take them.
The bindings must pass, for every `Attr` a script holds, its owner element or (when detached) its node document, so the `NodeID`s in the record stay valid.
A future `reclaim` overload can take the `AttributeNodeID`s to keep.
