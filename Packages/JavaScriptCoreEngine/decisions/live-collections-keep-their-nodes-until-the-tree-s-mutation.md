# Live collections keep their nodes until the tree's mutation count moves

A live `NodeList` or `HTMLCollection` keeps its query (`native.children`, `native.getElementsByTagName`, and the like) and the wrapped nodes it last found, with the tree's `mutationCount` at that time.
A read finds the nodes again only when the count has moved, so `for (i = 0; i < list.length; i++) list[i]` runs the query once, not once per index.
The count is the whole tree's, so any mutation anywhere makes every collection find its nodes again on its next read; that is a cost only for a loop that mutates and reads in turn.
Rejected: running the query on every read, which makes a loop over a document's elements quadratic.
Rejected: live collections in the DOM package, which would hold per-collection state in a value type that does not call out.
Collections that depend on more than the tree (a select's `selectedOptions`, a form's `elements`) do not use the count and run their query on every read.
`querySelectorAll()` and an `HTMLAllCollection`'s named items stay static snapshots, as the standard has them.
