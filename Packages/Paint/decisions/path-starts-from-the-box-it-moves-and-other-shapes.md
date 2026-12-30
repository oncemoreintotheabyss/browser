# path() starts from the box it moves, and other shapes from its containing block

Motion Path 1 draws every basic shape of an `offset-path` in the coordinate box of the containing block.
Paint does that for all but `path()`, whose coordinates it measures from the top left corner of the box that moves.

Upstream's `css/motion` tests say so: `offset-path-string-001.html` moves a box at `left: 300px` along `path('m 0 0 v 200')` and expects it to start where it was, while `offset-path-shape-shape-002.html` expects `shape()` to start from the containing block's padding box.
The spec's own `path()` examples were written before shapes had a coordinate box, and it still says of `offset-position: auto` that it is there "to allow a `path()` to start relative to the element's own position".

Following the text for `path()` too was rejected: pages written before `offset-path` took other shapes would have their boxes jump.
