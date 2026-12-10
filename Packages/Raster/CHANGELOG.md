# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Fitted dashed and dotted border sides to end in whole dashes and dots, and antialiased the joins between sides of different colors.
- Added drawing in the system UI font, upright or italic, at any weight.
- Added drawing of synthesized bold and oblique glyph runs.
- Added drawing of box shadows, outer and inner, and text shadows.
- Added drawing of linear, radial, and conic gradients, interpolating premultiplied colors.
- Drawing commands wholly outside the surface, after transforms and clips, are skipped: a band of a long page draws in less than half the time.
- Borders draw the `dashed` and `dotted` styles, following rounded corners.
- Borders draw the `double`, `groove`, `ridge`, `inset`, and `outset` styles.
- Added `DisplayListView`, a SwiftUI view that shows a display list at the display's scale.
- Added reference-image tests: the DisplayList fixtures drawn at 1x and 2x and compared with committed PNGs within a tolerance; `RASTER_RECORD_REFERENCE_IMAGES=1` writes them again.
- Added `PNGEncoder`, which encodes a `Bitmap` as PNG with ImageIO.
- Added `CoreGraphicsRasterizer`, which draws every display list command: fills, borders, glyph runs, images, clips, transforms, and opacity groups.
- Added the `Rasterizer` protocol, `RasterResources`, `Bitmap`, `Pixel`, and `RasterError`.
- Generated the Raster package.
