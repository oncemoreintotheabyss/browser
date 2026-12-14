# One tree owns the nodes of many documents

Chosen: a `DOMTree` holds every document that can exchange nodes with the others (in browser terms, one per agent), and each node records its node document.
Adopting a node into another document changes that record and leaves the node's `NodeID` alone.

Rejected: one arena per document.
Adoption would have to copy the subtree into the other document's arena, which changes every handle and breaks the identity scripts rely on (`adoptNode` returns the same object).
