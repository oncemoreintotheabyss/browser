# The reads that traversal is made of are inlinable

Chosen: `kind(of:)`, `nodeDocument(of:)`, the parent, child, and sibling reads, `hasChildren`, `following`, `followingSkippingDescendants`, `root(of:)`, and `contains` are `@inlinable`, and the row type they read is `@usableFromInline`.
Element name reads take one field out of the element's record in place instead of copying the record.
`hasClass` answers a class selector without building the class list.

Why: the prototype arenas in the benchmark live in the benchmark's own module, so the compiler inlines everything.
The real `DOMTree` is called from other modules, and measured through its public API it was 2 to 9 times slower than the prototype until this change.
Same machine and workload as the storage decision below, nanoseconds per node:

| `DOMTree` through its public API | Build | Match name | Match class | Walk to root | Rotate | Teardown |
|----------------------------------|------:|-----------:|------------:|-------------:|-------:|---------:|
| before                           |  71.2 |       33.1 |        92.8 |         45.2 |   36.4 |     22.1 |
| after                            |  70.3 |       12.8 |        29.4 |         15.1 |   14.8 |     21.6 |
| row arena prototype              |  15.4 |        7.5 |        10.2 |         18.9 |    8.2 |      0.7 |

What is left: matching compares strings where the prototype compares integers, and classes are parsed from the attribute on every read.
Build and teardown are dominated by one heap allocation per element that has attributes (its attribute list), plus the standard's validity checks on every append.
If building needs to be faster, the next step is to keep all attributes in one array owned by the tree, with each element holding a range into it; add that to the benchmark first.

Cost: the layout of a row is now visible to the compiler when it builds other packages, so changing it means rebuilding them.
It is still not something their source can name.
