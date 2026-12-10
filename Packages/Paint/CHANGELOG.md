# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Fixed right-to-left text being drawn backwards: fragments with an odd bidi level are shaped right to left.
- Added box shadows, outer and inner, and text shadows.
- Added gradients: linear, radial, and conic background layers, repeating or not.
- Added background images: each layer sized, positioned, repeated, and clipped, and the root's or body's images over the whole canvas.
- Added rounded corners: border-radius rounds backgrounds, borders, and overflow clips, with overlapping radii scaled down.
- Added text decorations: underlines, overlines, and line-throughs, propagated from ancestors, in each box's own color, style, and thickness.
- Added images: a replaced element's image is drawn into its content box.
- Selected text is highlighted behind the text, per line, in a color the caller gives (TextSelectionHighlight).
- Paint's notes say how absolutely and fixed positioned boxes reach it from Layout, and that right-to-left runs now need a direction on text fragments.
- Added floats to painting order: painted whole after block backgrounds and before inline content (CSS 2 appendix E, step 5).
- Added text: text fragments shaped through `GlyphRunShaping` (`SystemGlyphRunShaper` with the system's fonts) and drawn as glyph runs in the computed `color`, with display list fixtures for every fragment tree fixture of Layout's.
- Added `DocumentPainter`: a fragment tree and its styled tree to a display list, with the canvas background, background colors, borders, `visibility`, `opacity` groups, `overflow` clips, and stacking contexts ordered by `z-index` (CSS 2 appendix E), with edges snapped to device pixels.
- Generated the Paint package.
