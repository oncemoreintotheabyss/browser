# Lines that do not exist make no fragment

A line with no text, no preserved white space, no inline box with margins, padding, or borders, no atomic inline, and no forced break at its end is dropped, empty inline boxes on it included.
Section 9.4.2 says to treat it "as not existing for any other purpose", and its zero height would place nothing anyway.
A block whose only content is such a line has no line boxes, so its margins can collapse through it.
