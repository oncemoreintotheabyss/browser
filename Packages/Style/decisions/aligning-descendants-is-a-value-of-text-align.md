# Aligning descendants is a value of text-align

HTML says that `center`, and `div` and table parts with an `align` attribute, "align descendants": the blocks inside go to that side too, which `text-align` does not do.
It names no CSS for it.
We use `text-align: -webkit-center`, `-webkit-left`, and `-webkit-right`, which a page can also write.
Inheriting them gives what HTML asks for: the nearest ancestor that aligns decides, and a `text-align` in between ends it.

Rejected: a property of our own, which would have to be reset wherever `text-align` is set.
Also rejected: `margin-inline: auto` on the children, because a page's own margins would undo it and it would not keep them.

`align=absmiddle` centers only the text, as HTML has it.
