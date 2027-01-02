# A positioned child of a row takes a column

An absolutely positioned child of a table, row group, or row goes in an anonymous cell, as any other child that is not a table part does.

CSS Tables 3, section 2.2.1, says "For the purposes of these rules, out-of-flow elements are represented as inline elements of zero width and height", and the system's WebKit does the same.
So a `tr::before` with `position: absolute` takes the first column of its row, and the row's own cells start at the second.

Keeping the box as a child of the row, so that the columns stay put, was rejected: it would put the cells where no page that was tried in a browser expects them.
