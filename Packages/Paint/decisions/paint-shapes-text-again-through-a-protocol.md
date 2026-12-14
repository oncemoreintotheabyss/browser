# Paint shapes text again, through a protocol

A text fragment carries text, not glyphs (Layout's decision), so Paint shapes it in the style's font.
`GlyphRunShaping` is a one-method protocol so that Paint's tests can use a fake whose glyphs are the same on every machine; `SystemGlyphRunShaper` asks Typesetting's `FontResolver` and `TextShaper`, which Layout's `TextMeasurer` measured with, so the widths agree.
The `ComputedStyle` to `FontRequest` mapping is the same few lines as Layout's internal `StyledTextMeasurer.fontRequest`.
Rejected: glyphs in the fragment tree (a contract change in Layout, and the fragment tree would stop being portable between machines); depending on `Typesetting`'s internal fake shaper (it is not public).
Costs: each text run is shaped twice, once to measure and once to paint, and a run is shaped without its neighbors, as Layout measured it.
If Layout ever keeps its shaped runs, Paint should take them.
