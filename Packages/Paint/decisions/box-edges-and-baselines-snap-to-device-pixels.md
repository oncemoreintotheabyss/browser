# Box edges and baselines snap to device pixels

Raster draws exactly where the list says and leaves snapping to Paint or Layout.
Paint takes the device scale and rounds each edge of a background, border box, padding box, and clip to the nearest device pixel, so a box with a fractional position (margins of 21.44 for an `h1`) still has sharp edges.
Edges are rounded, not origin and size, so boxes that touch keep touching.
A border side's width is the distance between the rounded outer and inner edges, so a background, its border, and its clip agree; a side may come out a device pixel wider or narrower than its used width, and a side thinner than half a device pixel may vanish.
Rejected: no snapping (blurry edges on every box below a heading); snapping in Layout (Layout works in CSS pixels and knows no device); rounding to whole CSS pixels (wrong at 2x); CSS Values 4's "snap as a border width" (round widths down to whole device pixels, at least one), which is computed-value time and so belongs to Style; when Style does it, the widths reaching Paint are already whole.
