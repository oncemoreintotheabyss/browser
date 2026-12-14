# Storage: an arena of rows with 32-bit links

Chosen: every node is one fixed-size row in a single contiguous array owned by the `DOMTree`.
A row holds five links (parent, first child, last child, previous sibling, next sibling) as 32-bit row numbers, the node's kind, its node document, and an index into a side array for data only some kinds have (element names and attributes, character data, doctype identifiers).
A `NodeID` wraps the row number.

Measured with `script/benchmark` on an Apple M1, Swift 6.4.2, release build, 1,000,000 nodes, best of 7 rounds, nanoseconds per node:

| Candidate                                              | Bytes per node | Build | Match name | Match class | Walk to root | Rotate | Teardown |
|--------------------------------------------------------|---------------:|------:|-----------:|------------:|-------------:|-------:|---------:|
| class graph, child arrays, weak parent                 |             56 | 114.6 |       30.4 |        31.6 |        373.9 |   33.8 |     63.4 |
| class graph, sibling links, unowned(unsafe) back links |             80 |  26.8 |       14.9 |        16.3 |         61.6 |   16.5 |     34.1 |
| arena, one array of rows, 32-bit links                 |             28 |  15.8 |        7.5 |        10.3 |         17.1 |    8.2 |      0.7 |
| arena, one array per field, 32-bit links               |             28 |  34.5 |        8.3 |        10.7 |         13.2 |    7.7 |      0.7 |

Bytes per node counts the object or row only: the child-array graph also pays for each node's array buffer, and the arenas also pay for side-array entries.
A second run and a 50,000-node run gave the same ordering within a few percent.

Rejected:

- (a1) Class graph, each node owning an array of children with a weak parent.
  The idiomatic design and the slowest everywhere: 7 times slower to build than the row arena, 4 times slower to traverse, and 22 times slower to walk to the root, because every hop through a weak or strong reference is reference-counting traffic.
- (a2) Class graph with sibling links and `unowned(unsafe)` back links, the shape C++ engines use.
  It needs unchecked references to be competitive, a hand-written deinitializer so a long run of siblings does not overflow the stack when released, and is still about 2 times slower than the row arena to build and traverse and 3.6 times slower to walk to the root, at nearly 3 times the memory.
  Its nodes are not `Sendable`.
  Its one real advantage is that ARC frees unreachable nodes for free; the arena needs the sweep described above.
- (b2) Arena with one array per field.
  As fast as rows to traverse and a little faster to walk to the root, but 2 times slower to build (seven array appends per node instead of one), and building is what the HTML tree builder does all day.
- (c) Noncopyable node types.
  Considered and not benchmarked: a tree whose nodes have parent, sibling, and child links is a graph of shared references, which is exactly what unique ownership cannot express without falling back to indices or unsafe pointers.

Consequences for consumers: the tree builder gets appends that touch two rows; selector matching and style get traversal that reads one contiguous array and a tree they can read from another thread; layout gets the same; scripts get handles that survive mutation.
