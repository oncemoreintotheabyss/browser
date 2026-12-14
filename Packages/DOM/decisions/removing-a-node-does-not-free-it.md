# Removing a node does not free it

`removeChild` and `remove` unlink a node and leave it, with its subtree, in storage, where it can be inserted again.
Only `reclaim(keeping:)` frees nodes, when whoever knows which nodes are still referenced asks it to (see "How the JavaScript engine holds nodes").
Without scripts nobody needs to: a removed node stays allocated until its `DOMTree` is dropped.
