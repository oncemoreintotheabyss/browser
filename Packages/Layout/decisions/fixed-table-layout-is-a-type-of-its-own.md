# Fixed table layout is a type of its own

`FixedTableColumns` reads `col`s and the first row and shares the width out, and `TableColumns` stays the automatic algorithm alone.
CSS Tables 3 describes the fixed one as changes to the automatic one; written that way, every step would ask which of the two it is in.
It applies when `table-layout` is `fixed` and `width` is neither `auto` nor `max-content`.

Where the spec and upstream's tests differ, we follow the tests:

- A cell with a percentage and `box-sizing: content-box` adds its padding to the percentage; the spec ignores it.
- A `calc()` that mixes a length and a percentage counts as `auto`; the spec makes it two columns.

A table's max-content width still counts what its cells contain, because the spec changes only the min-content widths.
