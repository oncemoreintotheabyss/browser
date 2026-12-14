# Glyph positions are relative to the run's origin

`GlyphRun.origin` is a point on the baseline and each `Glyph.position` is relative to it.
Text can shape a run once and Paint can place it, or place it again after a scroll or a relayout that only moved it, by writing one point.
Rejected: absolute positions (simpler for the rasterizer by one addition per glyph, but every move rewrites every glyph); advances in place of positions (cannot express vertical offsets from mark positioning without a second array).
