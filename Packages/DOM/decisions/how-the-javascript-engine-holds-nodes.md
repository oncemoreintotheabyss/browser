# How the JavaScript engine holds nodes

The mechanism is built (`reclaim(keeping:)`, `isValid(_:)`, the generation in `NodeID`); the bindings that use it are not.
The protocol they must follow:

- Reference: a wrapper object on the JavaScript heap holds a `NodeID` and reaches the `DOMTree` through its realm.
  The tree never holds a reference to a JavaScript object, so there is no cycle between ARC and the garbage collector.
- Identity: the bindings keep one table per tree from `NodeID` to wrapper, weak in the collector's sense, so the same node always yields the same object.
  `NodeID` is `Hashable` for this, and a reclaimed node's `NodeID` never equals a later node's, so a stale table entry cannot answer for a new node.
- What is reachable: from a node, script can reach every node of its tree (through `parentNode` and `childNodes`), its node document (`ownerDocument`), a `template`'s contents (`content`), and through those, their trees in turn.
  `reclaim(keeping:)` keeps exactly that closure, plus each kept document's inert template document and each kept template contents' host (which scripts cannot reach, but which the hierarchy checks follow).
- Marking: when the collector marks a wrapper, it must treat every wrapper whose node is in that closure as reachable too, because script can navigate to it and may have put properties on it.
  `root(of:)`, `nodeDocument(of:)`, `templateContents(of:)`, and `host(of:)` give the edges.
- Sweeping: after marking, the bindings call `tree.reclaim(keeping:)` with the `NodeID` of every marked wrapper and every document the embedder keeps (each document shown in a browsing context, and any it holds for other reasons).
  Documents are not kept for being documents.
  The call frees everything else and returns how many nodes it freed.
  Then the bindings drop the table entries of wrappers the collector finalized; every remaining entry's `NodeID` is still valid.
- Everyone else who holds `NodeID`s across a reclaim (style and layout caches, change records not yet taken) must drop them or check `isValid(_:)` before reading.
  Reading through a reclaimed `NodeID` stops the program.
  The simplest order for the owner is: take the change log, reclaim, then let the other holders drop what `isValid` rejects.
- Mutation during traversal: handles are row numbers, not pointers, and rows do not move, so a handle held across a mutation stays valid and simply reports the node's new position.
  Live collections (`NodeList`, `HTMLCollection`) are the bindings' to compute; they can invalidate from the change log.
