# Basic shapes are typed once, when they are computed

`BasicShapeGrammar` reads a basic shape straight to `StyleOutput`'s `BasicShape`, taking its lengths from `ShapeLengths`.
A declaration is checked with placeholder lengths and kept as its component values; computing reads those again with the element's own lengths.
A specified form of each shape, with a second set of types and a conversion between them, was rejected: seven shapes and eight commands would be written out twice, and nothing reads the specified form.
It is the one grammar for `clip-path` and `shape-outside` too.

`rect()` and `xywh()` become insets, as CSS Shapes 1 computes them.
`path()` is kept as shape commands, not as its string, so whatever draws it draws one list of commands.
Its string is read by SVG 2's path data grammar, with arc radii unsigned and the x-axis rotation signed as SVG 1.1 has them, and a number with a trailing decimal point rejected as SVG 2 says.

A URL is kept as written, not resolved against its stylesheet: an `offset-path` URL that works is a fragment, which means the document wherever it is written.
