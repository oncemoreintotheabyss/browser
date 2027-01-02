# Cells paint the backgrounds of their columns and rows

Each cell paints the backgrounds of the column group, column, row group, and row it starts in under its own, as CSS Tables 3 (section 5.3.2) says, filling all of itself, with images placed by the whole column or row.
So the table's own background shows between cells set apart by `border-spacing`, and a cell that spans into other rows keeps the background of its first.
Layout says where a cell's column and group are (`BoxFragment.tableColumns`), since columns have no fragments; rows do.
Rejected: painting whole groups, then whole rows, then cells, as before, which fills the gaps.
Rejected: fragments for columns behind the cells, which hit testing would have to know to skip.
