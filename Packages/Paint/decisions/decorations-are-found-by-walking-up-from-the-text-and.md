# Decorations are found by walking up from the text, and drawn per fragment

A text fragment's decorations come from walking its text node's ancestors in the styled tree, which is where the decorating boxes are, stopping where CSS stops propagation; the computed style carries only each element's own decorations (StyleOutput's decision).
Each fragment draws its own pieces of the lines, so a decorated inline box broken across lines is decorated on every line without a pass of its own.
Positions come from the decorating box's font, through `GlyphRunShaping.fontMetrics(of:)`, a new requirement with a default (Ahem's proportions) so other conformers keep compiling and tests stay independent of installed fonts.
Rejected: lines spanning a whole inline box piece (one command per box, but a piece's rectangle is its border box, not the text's extent, and text inside it can be in other fonts); a new `DisplayList` command for decorations (a contract change for what fills and border sides already draw).
Known costs: metrics are read for every decorated fragment, and a wave is drawn straight.
