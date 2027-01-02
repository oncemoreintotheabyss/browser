# Collapsed borders are resolved in the box tree, and painted by the table

`CollapsedBorders` picks the winning border for each slot's edge when the box tree is built, by CSS 2's rules (section 17.6.2.1): cells, rows, row groups, columns, column groups, then the table.
Each cell, and the table, then has half the widest winner along each side as its border width, in place of its own, so that column and row sizing need to know nothing of the model.
The whole of a table's outer borders is therefore inside its border box, as CSS Tables 3 has it, where CSS 2 lets the outer half spill into the margin.
Layout gives Paint the borders as `BoxFragment.collapsedBorders`, one piece for each stretch of a line that is alike, and Paint draws them over the cells' backgrounds.
Rejected: each cell painting its own half, as CSS Tables 3 proposes, which cuts `double`, dashes, and odd widths down the middle and leaves the corners to chance.
Known limit: where two borders that tie in every way but color meet, the one between rows is painted over the one between columns.
