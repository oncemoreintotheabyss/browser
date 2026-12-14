# Reclaimed rows are reused, and stale `NodeID`s are caught

Chosen:

- `reclaim(keeping:)` marks the closure described above with one flag per row, then frees every unmarked row that is not already free.
  Freeing empties the node's side data (so strings and attribute lists are released), takes it out of the ID index and the template, host, and processing instruction tables, and puts the row on a free list.
  There is one free list per side array (character data, documents, fragments, doctypes, elements), so a reused row reuses its slot in that array too and nothing grows while a page churns nodes.
  A freed row is marked by having no node document.
- `NodeID` carries a 16-bit generation, and each row stores its current one in what was padding: the row is still 32 bytes.
  Freeing a row increments its generation, so every old `NodeID` of it is stale at once, not only after reuse.
  A row whose generation would reach 65,535 is retired instead of reused, so no generation repeats; that leaks one row per 65,535 reuses of it.
- Every read of a node a caller names checks the generation and stops the program on a mismatch, as passing a `NodeID` from another tree already did.
  It goes through two accessors (`row(of:)` and `checkedRow(of:)`); walks that follow stored links read rows directly, because a stored link always names a live node.
- Reuse is tested first by one counter, so building a tree that never had nodes reclaimed does not look at the free lists.

Cost, interleaved runs of `script/benchmark 1000000 public` on a loaded machine, nanoseconds per node:

| `DOMTree` through its public API | Build | Match name | Match class | Walk to root | Rotate | Teardown |
|----------------------------------|------:|-----------:|------------:|-------------:|-------:|---------:|
| before                           |  75.2 |       12.8 |        29.5 |         15.4 |   14.9 |     21.6 |
| generation checked on reads      |  78.7 |       14.2 |        31.9 |         15.5 |   16.5 |     21.9 |
| and free lists                   |  81.7 |       14.3 |        31.9 |         14.7 |   16.4 |     21.9 |

Element creation builds its record in place: routing it through a helper that takes the record as an argument, as the other kinds do, measured about 13 nanoseconds more per node built.

Rejected:

- 32-bit generations: `NodeID` takes 8 bytes in an array either way, but the row would grow from 32 to 36 bytes.
- Checking generations only in debug builds: a stale `NodeID` in a release build would silently read whatever node took its row, which is the bug this exists to catch.
  The measured cost is a few percent.
- Returning nil or doing nothing for a stale `NodeID` instead of stopping: most reads are not optional, and a stale handle means the holder broke the protocol above, unlike asking an element question of a text node, which is an ordinary confusion.
- Keeping every document implicitly: a document a script made and dropped (`createHTMLDocument()`) would never be freed.
- A reclaim that takes the dead nodes instead of the live ones: only the collector knows which wrappers died, but nodes without any wrapper (most of a parsed page) would need listing too.
- Reusing any free row for any kind: the side array slot of the old kind would leak, so a page that churns text and elements would grow without bound.
