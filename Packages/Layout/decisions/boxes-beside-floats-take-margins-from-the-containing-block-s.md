# Boxes beside floats take margins from the containing block's edge

A box that establishes a block formatting context goes beside floats if it fits: its border box starts at the right of the left floats or at its left margin from the containing block's edge, whichever is further right, and the same on the right.
So a float wider than the margin takes the margin up, as in browsers.
An `auto` width narrows to the space left (within `min-width` and `max-width`); `auto` margins are 0 there.
When it does not fit it moves down to where the next float ends.
CSS 2 allows narrowing and leaves the rest to the browser.
