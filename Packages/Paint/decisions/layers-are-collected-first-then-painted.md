# Layers are collected first, then painted

`StackingContextBuilder` walks the fragment tree once and sorts every stacking context and positioned box into the stacking context it belongs to (negative, level 0 in tree order, positive), recording the clips between them.
`LayerPainter` then paints each stacking context's normal flow in two walks (block backgrounds, then inline content) that skip layers.
Rejected: one walk that emits commands per step into separate buffers and concatenates them, which cannot place a positioned box's descendants correctly when they belong to an outer stacking context.
