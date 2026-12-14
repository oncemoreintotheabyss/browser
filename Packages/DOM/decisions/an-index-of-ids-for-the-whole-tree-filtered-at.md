# An index of IDs for the whole tree, filtered at lookup

Chosen: one dictionary for the whole `DOMTree` from ID to the rows of every element that has that ID, wherever the element is (any document, template contents, a detached subtree).
Only attribute changes and copies update it; insertion, removal, and adoption never touch it.
`element(withID:in:)` takes the candidates that are descendants of the root (a walk up from each candidate) and returns the first in tree order.
Tree order, not the order IDs were set, still decides between duplicates.

Rejected: an index per document of connected elements only, as engines keep for `getElementById`.
Keeping it right means walking every inserted or removed subtree for IDs on every insertion and removal, which the parser does all day, and adoption would have to move entries between documents.
The cost moved here is a lookup that grows with the number of elements sharing one ID across the tree, which is one in a valid page.

Cost: a set of an attribute checks whether its local name is two bytes long before comparing it with `id`.
Building the benchmark's tree measured 76 to 77 nanoseconds per node against 75 to 77 without the index (interleaved runs, `script/benchmark 1000000 public`; the workload has no IDs).
