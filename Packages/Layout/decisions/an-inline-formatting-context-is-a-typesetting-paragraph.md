# An inline formatting context is a Typesetting paragraph

Each inline formatting context is handed to Typesetting whole: a text node is a `TextSpan` (after phase I of white space processing, which stays here, because collapsing crosses inline box boundaries and Typesetting takes text as already collapsed), an inline box an `InlineBox` over its spans with its margin, border, and padding as start and end edges and its own `white-space`, `word-break`, and `overflow-wrap`, an atomic inline a span of its own, and an empty inline box one empty span.
Typesetting breaks lines (UAX #14 with CSS's tailorings), reorders them (UAX #9), shapes whole runs, and places runs, atomic inlines, and box fragments; Layout reads each `TextLine` back into the items it already aligned vertically and turned into fragments (`LinePlacement`), and keeps line boxes, `vertical-align`, `text-align`, and the existence rule of section 9.4.2.
Rejected: keeping Layout's own breaker and measuring words through Typesetting (breaks only at spaces, left to right, kerning lost between words).

What Typesetting leaves to Layout, and how it is done:

- Line widths beside floats.
  Typesetting breaks a paragraph at one width; a line beside a float has another.
  `LineSource` keeps the lines from one call, and when the width the floats leave changes, breaks again what is left of the paragraph from the start of the next line (`ParagraphSlice`: the span there cut, boxes that ended dropped, boxes already started without their start edge).
  Without floats a paragraph is broken once.
  Bidi is then resolved per slice, which only matters for a paragraph with floats and mixed directions.
- Floats and absolutely positioned boxes are not in the paragraph; each is a marker at a UTF-16 offset.
  A float is met on the line whose range holds its offset, or ends at it with no forced break (it was reached before what follows); it goes beside the line if it fits beside the content before it (spaces before it left out), and the line is broken again at the narrower width.
  An absolutely positioned box's static position is on the line that holds the character after it.
- Phase II at the start of the paragraph: collapsible spaces there are removed before Typesetting sees them.
  Later lines start after a break opportunity, which is never before a space, or after a preserved line feed, around which phase I now removes collapsible spaces (section 4.1.1, step 1).
- What a line's runs leave out: a preserved tab is a `"\t"` fragment from where the text before it ends, as wide as the tab stop rule makes it; preserved spaces hanging at the end (`pre-wrap`) are added to the text before them, so they are in `text` and the width as before; collapsible ones are gone, as they were.
- Runs of one text node at one bidi level that touch become one text fragment; a fragment's text is in logical order.

A float at the end of a line's content now follows that line, not the one before: the old breaker met a float after the last word while the line above was still open.
`floats/beside-lines` changed its order for that, with the same geometry.
