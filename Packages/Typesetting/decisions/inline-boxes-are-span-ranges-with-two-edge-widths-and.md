# Inline boxes are span ranges with two edge widths, and lines report their fragments

`Paragraph.inlineBoxes` lists boxes as ranges of span indices with a start and an end edge width (margin, border, and padding summed) and the box's `direction`.
Nesting is read from the ranges; equal ranges nest in list order, parents first.
An empty box is given one span of empty text, so that it has a place in the text and an unambiguous parent: with bare empty ranges, a box between spans 3 and 4 could be the last child of a box ending at 4 or a sibling after it.
Rejected: open and close markers in the span list (not additive, and every consumer would have to balance them); parent indices (the ranges already say it); edge widths on `TextSpan` (a box spans several spans, and its end edge belongs on its last span's line, not on every span's).

Typesetting takes the summed widths, not margin, border, and padding apart, because it only needs room; Layout knows the parts and draws them.
The edges are the box's start and end by its own `direction`, as CSS 2 §8.6 says ("When the element's 'direction' property is 'ltr', the left-most generated box of the first line box in which the element appears has the left margin...").
CSS Writing Modes 3 §2.4.5's example speaks of the parent's direction; we follow CSS 2, where the margin that is the start is the box's own, and Layout can pass the parent's direction if that turns out to be what browsers do.

Where an edge falls: CSS Text 3 §5.5 puts a break at a box's start or end "immediately before/after the box (at its margin edge)", and inline box boundaries add no break opportunities.
So the start edge rides with the box's first character and the end edge with its last, and each is charged to that character's position (`InlineBoxTree.edgeWidth(ofLine:)`, a prefix sum) when a line is fitted.
A box whose last character is a hanging space keeps its end edge on that line, in `width`, after the content: the space hangs, the padding does not.
Rejected: charging edges to the advance table (they would vanish with hanging white space and be counted in `trailingWhitespaceWidth`).

Placing a line: its items, plus an empty piece for each box whose edge is on the line but that has nothing else there (an empty box, or a box whose only character on the line hangs), are put in visual order by their levels (an empty piece takes the level of the character before it on the line).
Then `LinePlacer` walks them left to right; a fragment is a run of adjacent pieces in the box, so bidi reordering can split a box into several fragments on one line, and the left- and right-most get the edges by CSS Writing Modes 3 §2.4.5.
Rejected: zero-width open and close markers ordered by the bidi algorithm with the text (as LayoutNG does): their place would follow the levels of neighboring text, not the left-most and right-most rule the specs state.
`unicode-bidi` other than `normal` on an inline box (embed, isolate, override) is not supported yet: boxes are transparent to the bidi algorithm.
`box-decoration-break: clone` is not supported either.
