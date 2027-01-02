# Tables are laid out whole

A table was rows of cells in columns of equal say, and little more.
In the last day it got the rest of the CSS chapter: column widths that weigh what is in them, percentages, the fixed algorithm, cells that span rows, baselines, captions, borders that collapse into one another, anonymous tables around stray rows, backgrounds on columns, hidden empty cells, and positioned children.

The surprise was who paints what.
A row has a background, but nothing of a row is ever drawn: each cell draws its column's, its group's, and its row's background under its own, so the table shows in the gaps.
That reads like a detail until a cell has `position: relative` and is painted later than the table, apart from it.
The first version left such a cell with no row behind it, and only a page made to check something else showed it.
What is under a part now belongs to the table, and what is its own goes with the part.

Still to do: what `col` and `colgroup` elements tell scripts about their size, and the upstream parsing tests, which need to run in Style.
