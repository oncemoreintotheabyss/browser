# What the markup keeps

`content` keeps what the elements say and drops how the page looked.

| Dropped | Kept |
| --- | --- |
| `style`, `class`, `data-` attributes, event handlers, and the attributes HTML lists as obsolete for looks | `id` and `name`, which links and footnotes lead to |
| `width` and `height` of tables and cells | Those of pictures and videos |
| | The classes `caption` and `language-…`: the first tells a caption that is no `figcaption`, the second is HTML's own advice for code |
| `font`, `center`, and a `span` without attributes | A `span` with a language or a direction |
| A `div` around one element, or around the whole article | A `div` that a link leads to |

Text right in a `div` or `section` becomes a paragraph.
Two or more `br` in a row end one, and a single `br` stays: it can be a verse or an address.

Code, quotations, lists, and formulas are not touched inside, except for these attributes.

## Tables

HTML has [heuristics](https://html.spec.whatwg.org/multipage/tables.html#the-table-element) for telling a table of data from one that lays out the page, and they come first: a role, a caption, a header cell.
Of the tables they leave open, one is for layout when it has one row or one column, or when a cell holds a heading or another table.
Those come from the pages looked at.
Rejected: counting borders and colored rows, as HTML also suggests, because old pages give them to both.

A layout table gives way to its cells' contents, in order.

## Formulas

Wikipedia hides each formula and shows a picture of it, which it hides from screen readers.
The formula is the content, so a hidden element that holds only a `math` stays, and the picture goes.
