# A table is a block whose contents are rows of cells laid out as blocks

As with flex containers, the table box goes through `BlockLayout` (its width by `resolvedTable`: shrink-to-fit around its columns when `auto`, never below their minimum, centered by `auto` margins) and only its contents are table layout.
Column widths are CSS 2's automatic algorithm in the form browsers share (each column's minimum and maximum from its cells' min-content and max-content contributions; a table between the sums spreads the difference by how far apart each column's are, a wider one over the maximums by proportion).
Each cell is a block laid out at its column's width, then stretched to its row's height with its contents moved down for `vertical-align: middle` and `bottom`.
Rows and row groups have fragments, so Paint draws their backgrounds under the cells with no change.
Rejected for now: a separate table wrapper box holding captions (captions are inside the table's box, above the rows, until the wrapper is needed for `caption-side` and the table's borders), and the fixed algorithm, which needs `table-layout`.
Every other gap is an issue.
