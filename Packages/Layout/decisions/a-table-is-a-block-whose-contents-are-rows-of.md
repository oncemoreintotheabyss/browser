# A table is a block whose contents are rows of cells laid out as blocks

As with flex containers, the table box goes through `BlockLayout` (its width by `resolvedTable`: shrink-to-fit around its columns when `auto`, never below their minimum, centered by `auto` margins) and only its contents are table layout.
Column widths are CSS Tables 3's automatic algorithm: each column has a minimum, a maximum, a percentage, and whether it has a width of its own, and a table gives columns with a percentage what they ask for first, then those with a width, then the rest.
A `width` on a cell or `col` is what the column wants, never its minimum, so a table too narrow for its widths takes from them; the spec makes a `col`'s width a minimum, and upstream's `tentative/column-widths.html` does not.
A `col`'s width replaces its `colgroup`'s, where the spec takes the larger, also as upstream's tests have it.
Percentages make a table with `width: auto` wider, up to its container, but not its max-content width, so a table in a cell does not widen that cell.
Each cell is a block laid out at its column's width, then stretched to its row's height with its contents moved down as `vertical-align` says.
A cell's own `height` does not count below its baseline, so a tall cell aligned by it does not make its row taller still; upstream's `tentative/baseline-td.html` expects that.
A cell that spans columns or rows widens them only when together they are too small for it, cells that span fewer first: columns as a table as wide as the cell would share it, and rows each in proportion to its size.
Rows with nothing else in them give it all to the last one; the spec does not say what to do with rows of no height.
Rows and row groups have fragments, so Paint draws their backgrounds under the cells with no change.
A table with captions has one fragment, its wrapper box, whose `tableGrid` is the box with the border, padding, and background; so its position, size, transform, and stacking are the wrapper's, as CSS Tables 3 asks, with nothing to look up twice.
Rejected: a fragment for each of the two boxes, since everything that finds a box by its node expects one.
Margins between captions do not collapse, and a table is at least as wide as its captions, both as upstream's `tentative/caption.html` has it; the specification collapses the margins.
Every other gap is an issue.
