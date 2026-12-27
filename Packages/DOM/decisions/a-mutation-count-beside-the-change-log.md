# A mutation count beside the change log

Chosen: `mutationCount`, a number every mutation raises in the same primitives the change log records in, whether recording is on or not.
A reader that caches something computed from the tree, such as a script engine's live collections, compares it to know its answer is stale, without draining or reading the log.
Rejected: reading the change log, since the log has one owner that drains it, and a second reader would need its own log or a way to share one.
Rejected: a count per node or per subtree, which would let a collection over one element ignore mutations elsewhere, but costs a walk up the ancestors on every mutation; one count for the tree is one addition.
The count wraps rather than traps, and at one mutation a nanosecond it would take centuries to.
