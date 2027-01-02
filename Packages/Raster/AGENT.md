# Raster

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

Turns a display list into pixels.
Draws every command the DisplayList package defines with CoreGraphics and CoreText into a bitmap of a given size and scale factor, and encodes bitmaps as PNG with ImageIO.

Not here: deciding what to draw (Paint), shaping or measuring text (Text), decoding images (Images), layers, scrolling, and animation (Compositor).
No AppKit, no UIKit.

## Contract

Exposed to other packages:

- `Rasterizer`: the protocol callers hold.
  One requirement, `render(_:size:scale:resources:) throws -> Bitmap`, and a convenience without resources.
- `CoreGraphicsRasterizer`: the CPU backend.
  Stateless and `Sendable`.
- `RasterResources`: what the list names but does not hold.
  `images: [ImageIdentifier: CGImage]`, `fonts: [FontIdentifier: Data]`.
- `Bitmap` and `Pixel`: the result as plain data.
  RGBA, 8 bits per channel, sRGB, premultiplied, rows top to bottom, no row padding.
  `makeImage()` gives a `CGImage`.
- `PNGEncoder`: `encode(_: Bitmap) throws -> Data`.
- `RasterError`.
- `DisplayListView`: a SwiftUI view that shows a display list at the display's scale, for the engine adapter to embed.

Consumed from other packages: every public type of `DisplayList` (`../DisplayList`), and `FontDaemon` from `Typesetting` (`../Typesetting`), the process's one lock around font daemon calls (see Decisions).

What the CoreGraphics backend does with each command:

- Surface: starts transparent.
  `size * scale` pixels, rounded up; 1 to 16384 pixels on a side, otherwise `RasterError.invalidSurface`.
- `fillRectangle`, `fillRoundedRectangle`: antialiased fills.
  On whole device pixels they are exact.
  Corners are quarter ellipses; radii are clamped to the rectangle but not otherwise corrected (the producer resolves overlapping radii).
- `drawBorder`: the band between the border box and the padding box, whose corners are rounded by the outer radii less the side widths.
  Sides join on the line from the outer corner to the inner corner.
  Every style is drawn (see Decisions for the proportions and their limits).
- Fonts: an installed face by its PostScript name (anything else found counts as not found; found inside `FontDaemon.ask`), a loaded one from the resources' font data, and `systemUI` from `CTFontCreateUIFontForLanguage(.system)`, italic through its symbolic traits; variations, `wght` among them, are applied to the descriptor.
- Synthetic styles: a run whose font has `syntheticOblique` is sheared 14 degrees (CSS's default oblique angle) about its baseline; one with `syntheticBold` is filled and stroked in its color with a line 1/24 of the font size wide, which thickens each stroke without moving the glyphs.
- `drawGlyphRun`: glyph outlines filled with CoreText, gray antialiasing, fractional positions kept.
  A run whose font cannot be found draws nothing.
- `fillGradient`: clipped to its rectangle, drawn with `CGGradient`: `drawLinearGradient`, `drawRadialGradient` under a scale to the ellipse's radii, and `CGContextDrawConicGradient` (CSS's 0 degrees is CoreGraphics' -90), each extended past both ends.
  CoreGraphics interpolates unpremultiplied, so between two stops whose alphas differ 15 more stops are added along the premultiplied path (`GradientStops`).
  One stop fills with its color; a radial gradient with a zero radius fills with its last.
- `drawBoxShadow` and `drawTextShadow`: CoreGraphics' shadow, cast by the shape drawn 100,000 pixels to the left with the shadow offset back by as much, so only the shadow lands (`Painter+Shadow`).
  An outer shadow is clipped to outside its box (even-odd), cast by the box grown by its spread; an inner one is clipped to its box and cast by a frame around the box shrunk by its spread.
  `RoundedRectangle.spread(by:)` in DisplayList shapes the corners of both.
  Offsets and blur are converted to device pixels, the vertical offset turned back (CoreGraphics applies it as `y`-down in a bitmap context's `y`-up device space; the reference images showed it).
  CSS's blur radius is CoreGraphics' blur amount, as in WebKit.
- `drawImage`: the source part scaled to the destination with CoreGraphics' default interpolation.
  An image missing from the resources draws nothing.
- `pushClip`, `pushRoundedClip`, `pushGlyphClip`, `pushTransform`, `pushOpacity` and their pops: one stack.
  `pushGlyphClip` clips to one path of every glyph's outline (`CTFontCreatePathForGlyph`), slanted and stroked as the run's synthesized styles draw it, by the nonzero rule; with no outline it clips to nothing.
  A pop closes the innermost push whatever its kind, a pop with nothing open is ignored, and pushes left open are closed at the end.
- Culling: a drawing command whose bounds (`CommandBounds`) miss what the open transforms and clips leave of the surface is skipped.
  Pixels do not change.

## Conformance

There is no upstream suite for a rasterizer.
The tests are instead:

- Exact tests (`FillTests`, `ScopeTests`, `BorderTests`, `ImageTests`): geometry on whole pixels, compared without tolerance.
- `GlyphRunTests`: where ink lands and how fonts are resolved, without comparing pixel values.
- `ReferenceImageTests`: each fixture in `../DisplayList/Tests/Fixtures/` drawn at 1x and 2x on a 400 by 200 surface and compared with a PNG in `Tests/Fixtures/ReferenceImages/`.

### Reference images

A comparison allows each channel to be off by a tolerance and a share of the pixels to be off by more, since antialiasing and font rendering differ slightly between OS versions and between a developer's machine and CI.
Geometry fixtures: 8 per channel, 0.1% of pixels.
The text fixture: 48 per channel, 1% of pixels.
Loosen these only with evidence from a failing run's difference image, and say why here.

To write the reference images again after an intended change, then look at every one of them before committing:

```sh
RASTER_RECORD_REFERENCE_IMAGES=1 script/test
```

When a comparison fails, the test message gives the number of differing pixels and the largest channel difference, and two files are written to `.build/reference-image-failures/`: `<name>.actual.png`, what was drawn, and `<name>.difference.png`, white where the two agree, yellow where they differ within the tolerance, and red where they differ by more.
That folder is not committed.
CI does not upload it (that would be a change to the shared workflow), so for a failure that only happens on CI, read the numbers in the log.

Only fonts that ship with every macOS and iOS are used: Helvetica, Courier, Times New Roman, and in one test Geneva.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
