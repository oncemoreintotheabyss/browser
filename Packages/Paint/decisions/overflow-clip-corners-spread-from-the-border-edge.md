# Overflow clip corners spread from the border edge

The corners of an overflow clip edge outside the border box are the border box's corners, spread as an outer shadow's are.
CSS Overflow 4, section 3.2, asks for "an outer `box-shadow` with a spread radius of the same cumulative offset from the box's border edge".

The references of `overflow-clip-margin-010.html` and `overflow-clip-margin-visual-box-and-value-with-border-radius.html` in web-platform-tests spread the padding edge's corners instead, by the distance from there.
A small corner then comes out tighter: 27.52 pixels where the spec's text gives 30.
Following them was rejected, since the text names the border edge.
