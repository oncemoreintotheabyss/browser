# br and wbr are generated content

HTML gives `br` the style `display-outside: newline` and `wbr` the style `display-outside: break-opportunity`, which no specification defines.
The user-agent stylesheet says the same with generated content: `br::before` is a line feed with `white-space: pre-line`, and `wbr::before` is U+200B, so Layout needs to know nothing of either element.
The line feed inherits the `clear` of its `br`, and Layout starts the line after such a break below the floats.
Rejected: marking them in the styled tree, as `img` is, for Layout to make a break of: one more kind of node for what a character already does.
Known limits: a line feed in any inline box of its own with `clear` clears too, a page's own `br::before` rule can take the break away, and a `br` with `display: block` is a line of its own after the one it ends.
