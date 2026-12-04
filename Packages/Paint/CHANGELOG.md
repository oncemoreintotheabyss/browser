# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added text: text fragments shaped through `GlyphRunShaping` (`SystemGlyphRunShaper` with the system's fonts) and drawn as glyph runs in the computed `color`, with display list fixtures for every fragment tree fixture of Layout's.
- Added `DocumentPainter`: a fragment tree and its styled tree to a display list, with the canvas background, background colors, borders, `visibility`, `opacity` groups, `overflow` clips, and stacking contexts ordered by `z-index` (CSS 2 appendix E), with edges snapped to device pixels.
- Generated the Paint package.
