# Raster

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

Turns a display list into pixels. Draws every command the DisplayList package defines with CoreGraphics and CoreText into a bitmap of a given size and scale factor, and encodes bitmaps as PNG with ImageIO.

Not here: deciding what to draw (Paint), shaping or measuring text (Text), decoding images (Images), layers, scrolling, and animation (Compositor). No AppKit, no UIKit.

## Contract

Exposed to other packages:

- `Rasterizer`: the protocol callers hold. One requirement, `render(_:size:scale:resources:) throws -> Bitmap`, and a convenience without resources.
- `CoreGraphicsRasterizer`: the CPU backend. Stateless and `Sendable`.
- `RasterResources`: what the list names but does not hold. `images: [ImageIdentifier: CGImage]`, `fonts: [FontIdentifier: Data]`.
- `Bitmap` and `Pixel`: the result as plain data. RGBA, 8 bits per channel, sRGB, premultiplied, rows top to bottom, no row padding. `makeImage()` gives a `CGImage`.
- `PNGEncoder`: `encode(_: Bitmap) throws -> Data`.
- `RasterError`.
- `DisplayListView`: a SwiftUI view that shows a display list at the display's scale, for the engine adapter to embed.

Consumed from other packages: every public type of `DisplayList` (`../DisplayList`).

What the CoreGraphics backend does with each command:

- Surface: starts transparent. `size * scale` pixels, rounded up; 1 to 16384 pixels on a side, otherwise `RasterError.invalidSurface`.
- `fillRectangle`, `fillRoundedRectangle`: antialiased fills. On whole device pixels they are exact. Corners are quarter ellipses; radii are clamped to the rectangle but not otherwise corrected (the producer resolves overlapping radii).
- `drawBorder`: the band between the border box and the padding box, whose corners are rounded by the outer radii less the side widths. Sides join on the line from the outer corner to the inner corner. Every style is drawn (see Decisions for the proportions and their limits).
- Fonts: an installed face by its PostScript name (anything else found counts as not found), a loaded one from the resources' font data, and `systemUI` from `CTFontCreateUIFontForLanguage(.system)`, italic through its symbolic traits; variations, `wght` among them, are applied to the descriptor.
- Synthetic styles: a run whose font has `syntheticOblique` is sheared 14 degrees (CSS's default oblique angle) about its baseline; one with `syntheticBold` is filled and stroked in its color with a line 1/24 of the font size wide, which thickens each stroke without moving the glyphs.
- `drawGlyphRun`: glyph outlines filled with CoreText, gray antialiasing, fractional positions kept. A run whose font cannot be found draws nothing.
- `fillGradient`: clipped to its rectangle, drawn with `CGGradient`: `drawLinearGradient`, `drawRadialGradient` under a scale to the ellipse's radii, and `CGContextDrawConicGradient` (CSS's 0 degrees is CoreGraphics' -90), each extended past both ends. CoreGraphics interpolates unpremultiplied, so between two stops whose alphas differ 15 more stops are added along the premultiplied path (`GradientStops`). One stop fills with its color; a radial gradient with a zero radius fills with its last.
- `drawBoxShadow` and `drawTextShadow`: CoreGraphics' shadow, cast by the shape drawn 100,000 pixels to the left with the shadow offset back by as much, so only the shadow lands (`Painter+Shadow`). An outer shadow is clipped to outside its box (even-odd), cast by the box grown by its spread, corner radii grown with it; an inner one is clipped to its box and cast by a frame around the box shrunk by its spread. Offsets and blur are converted to device pixels, the vertical offset turned back (CoreGraphics applies it as `y`-down in a bitmap context's `y`-up device space; the reference images showed it). CSS's blur radius is CoreGraphics' blur amount, as in WebKit.
- `drawImage`: the source part scaled to the destination with CoreGraphics' default interpolation. An image missing from the resources draws nothing.
- `pushClip`, `pushRoundedClip`, `pushTransform`, `pushOpacity` and their pops: one stack. A pop closes the innermost push whatever its kind, a pop with nothing open is ignored, and pushes left open are closed at the end.
- Culling: a drawing command whose bounds (`CommandBounds`) miss what the open transforms and clips leave of the surface is skipped. Pixels do not change.

## Conformance

There is no upstream suite for a rasterizer. The tests are instead:

- Exact tests (`FillTests`, `ScopeTests`, `BorderTests`, `ImageTests`): geometry on whole pixels, compared without tolerance.
- `GlyphRunTests`: where ink lands and how fonts are resolved, without comparing pixel values.
- `ReferenceImageTests`: each fixture in `../DisplayList/Tests/Fixtures/` drawn at 1x and 2x on a 400 by 200 surface and compared with a PNG in `Tests/Fixtures/ReferenceImages/`.

### Reference images

A comparison allows each channel to be off by a tolerance and a share of the pixels to be off by more, since antialiasing and font rendering differ slightly between OS versions and between a developer's machine and CI. Geometry fixtures: 8 per channel, 0.1% of pixels. The text fixture: 48 per channel, 1% of pixels. Loosen these only with evidence from a failing run's difference image, and say why here.

To write the reference images again after an intended change, then look at every one of them before committing:

```sh
RASTER_RECORD_REFERENCE_IMAGES=1 script/test
```

When a comparison fails, the test message gives the number of differing pixels and the largest channel difference, and two files are written to `.build/reference-image-failures/`: `<name>.actual.png`, what was drawn, and `<name>.difference.png`, white where the two agree, yellow where they differ within the tolerance, and red where they differ by more. That folder is not committed. CI does not upload it (that would be a change to the shared workflow), so for a failure that only happens on CI, read the numbers in the log.

Only fonts that ship with every macOS and iOS are used: Helvetica, Courier, Times New Roman, and in one test Geneva.

## Decisions

Newest first. What was chosen, what was rejected, and why.

### Commands outside the surface are skipped, here rather than by each caller

Before drawing a command, the painter compares a rectangle that holds everything the command may paint with `boundingBoxOfClipPath`, which is what the surface and the open clips leave, in the current coordinates, so any transform is accounted for. That rectangle is asked of CoreGraphics once per scope and kept until the next push or pop. Bounds: the rectangle of a fill, the outline of a border, the destination of an image; a glyph run's glyph origins widened by three ems above and two ems below and to each side, since a glyph's ink is not known without its outline and only a command wholly outside may be skipped. CoreGraphics does not do this itself: a glyph run outside the surface still costs its full price.

Measured with SwiftEngine's `BandDrawingBenchmark` (a 137 KB article, 2,642 commands, 41 bands of 900 by 1024 CSS pixels at 2x, release build, each band's best of five, including making the `CGImage`): drawing the whole list moved up for each band took 7.1 to 8.0 ms a band without culling and 3.1 ms with it; an empty list takes 1.8 ms (the surface and the two copies of its pixels). Rejected: culling in the caller, by cutting each band's list to the commands that meet the band. It measured 2.9 ms, 0.2 ms better, but needs its own copy of every command's bounds, cannot see through transforms without redoing the painter's work, and helps only that caller. The first version asked CoreGraphics for the clip's box for every command and built arrays for each glyph run's bounds; that cost 1.2 ms a band, which keeping the box per scope and one pass over the glyphs removed.

### The SwiftUI view lives in this package and draws synchronously

`DisplayListView` is one small file here, not a third package. It needs nothing but a `Rasterizer` and SwiftUI, which is a system framework every consumer of the view already links; a package of its own would add a manifest, scripts, and a CI job for forty lines. Move it out if it grows a scroll view, tiling, or input handling: that is Compositor territory. It draws the whole list in `body`, on the main actor, each time its inputs or the display scale change. Rejected for now: drawing in a task and showing the previous image meanwhile. That is the right design for a real page, and it needs the tiling and invalidation that do not exist yet. A list that cannot be drawn leaves the view empty at its size; it does not throw or trap.

A file that imports both SwiftUI and DisplayList sees two `Color`s, `Font`s, `Rectangle`s, and `RoundedRectangle`s, and `DisplayList.Color` does not help, because `DisplayList` there means the type, not the module. Write the module selector: `DisplayList::Color`.

### Border sides that differ are painted in a group, then cut to the band

When the sides differ in color, or any has a style other than a solid line, each side's part of the box is filled, without antialiasing and replacing what is under it, inside a transparency layer that is clipped to the band. The band's antialiased edge is therefore applied once. Rejected: clipping to each side's part and filling the band four times. Where two sides both touch a pixel on the band's curved edge, that pixel is blended twice and comes out heavier than the same border in one color; `BorderTests.roundedSidesTogetherCoverWhatOneColorCovers` caught it. Rejected: antialiasing the joins by filling each side's part antialiased: two half-covered fills leave the background showing through as a faint diagonal line.

When every side is one fill (`solid`, `inset`, `outset`: the usual multi-colored border), the joins are antialiased anyway, without that line: inside the same clipped layer the first side's color fills the whole band (not antialiased, since the clip does that once), and each later side's part is filled over it with antialiasing. A pixel on a join is then a blend of the two sides' colors, as in browsers, and the band is always wholly covered underneath. Sides with patterns or lines of their own (`dashed`, `dotted`, `double`, `groove`, `ridge`) keep the cut joins, since a base color would show through their gaps; their joins are jagged at 1x. A border of one color takes neither path and is a single fill.

A side's part of the box is a six-cornered polygon: the two outer corners, the two corners of the padding box, and, where the padding box's corner is itself rounded, the far corner of that curve's bounding box. Rejected: half planes through the outer and inner corners. They are unbounded, and reach the band on the far side of the box.

### Every border style is drawn; dash patterns are fitted to their side

Each side is painted in its own style inside the group described below, so styles can differ per side and all of them follow rounded corners.

- `double`: the side's color, with the middle third of the width cleared. A side thinner than 3 CSS pixels is solid, since it has no room for a gap.
- `inset`, `outset`: the top and left sides in one shade and the bottom and right in the other. The dark shade is two thirds of each color component; the light shade is the color itself.
- `groove`, `ridge`: the outer half of the width as `inset` and the inner half as `outset`, or the reverse.
- `dashed`: a stroke along the middle of the band, dashes three times the side's width, a whole dash at each end and the gaps (about as long as a dash) stretched to fit; a side too short for two dashes is one (`BorderPattern`).
- `dotted`: the same stroke with round dots as wide as the side, a whole dot at each end, spread evenly about a dot apart.

A side's length for fitting is along the middle of its band, its straight part and half of each corner's curve (Ramanujan's approximation of a quarter ellipse), since the joins cut the corners about in half; the pattern still starts from the middle of the side, so `phase` puts a dash, a dot, or the middle of a gap there.

A side's stroke is two paths that start at the middle of the side and run outward through the whole corner at each end (`BorderSideLine`); the side's region trims them at the joins. Starting in the middle makes the pattern symmetric without measuring the length of a curve.

Limits: CSS leaves all of these proportions to the browser. On a rounded corner the half-arc length is an approximation, so a dash there can end a little short of or past the join. Where a rounded corner joins sides of different widths, dots (which are as wide as their own side) do not fill the band. Browsers lighten very dark colors so that a black groove is still visible; here black stays black and the two halves look the same.

### Text: gray antialiasing, subpixel positions, no LCD smoothing

Font smoothing is off, so glyph edges are gray, never colored: colored fringes depend on the display and are wrong on a transparent surface, and they would make reference images depend on a system setting. Subpixel positioning is on and quantization off, so a glyph lands where the display list says, which keeps Layout's advances and the picture in agreement.

### Fonts are resolved once per render, by exact PostScript name or from data

`FontSource.installed` goes through `CTFontCreateWithName`, and the result is used only if its PostScript name is the one asked for: CoreText answers an unknown name with a fallback font, in which every glyph identifier would be wrong, so the run is skipped instead. `FontSource.loaded` goes through `CTFontManagerCreateFontDescriptorFromData`, which does not register the font with the system. Variation axes are applied with `kCTFontVariationAttribute`. Resolved fonts are remembered for one render. Limits: font data is parsed again on every render (a cache that outlives a render belongs with whoever owns the resources); a collection file gives its first face; the variation path has no test because no font that ships everywhere is known to expose stable axes.

### Images: crop on whole pixels, default interpolation

When `source` is on whole image pixels, the image is cropped first, so that scaling samples nothing outside the source (no bleeding from a neighboring sprite). A fractional `source` draws the whole image under a clip, which can bleed by a fraction of a pixel at the edges. Interpolation is CoreGraphics' default until `image-rendering` exists in the display list. Rejected: forcing nearest-neighbor, which is exact but wrong for photographs.

### The result is a plain-data `Bitmap`, not a `CGImage`

`render` returns bytes in a fixed layout. Tests read pixels directly, the value is `Sendable` and `Hashable` without ceremony, and nothing about it says CoreGraphics. The cost is one copy of the pixels per render. `makeImage()` converts when a `CGImage` is wanted.

### The backend boundary is a one-method protocol

`Rasterizer` has one requirement, and `CoreGraphicsRasterizer` is one conformance. A Metal backend is a second conformance, and callers that hold `any Rasterizer` do not change. Resources are `CGImage` and font `Data`, which a Metal backend can also consume (it uploads one and builds glyph atlases from the other). Rejected: a single free function, which leaves nowhere for a backend to keep a device, pipelines, or a glyph cache between renders. Rejected: a drawing-primitive protocol (`fill`, `clip`, `drawGlyphs`) that backends implement beneath shared command handling; a GPU backend wants to batch and reorder whole lists, not be called once per primitive. Known limit: the protocol returns pixels in memory. A Metal backend that presents straight to a layer will want a second entry point that takes a drawable; that is an addition, not a change.

### Malformed lists are drawn, not rejected

One stack serves clips, transforms, and opacity groups, as the DisplayList contract allows. Any pop closes the innermost push. Nothing traps, and nothing is thrown for an unbalanced list: a browser should draw what it can.

### No pixel snapping

Rectangles are drawn where the list says. A fill on fractional device pixels gets antialiased edges. Snapping boxes to device pixels is a layout and paint decision (it must agree for backgrounds, borders, and clips of the same box), so it is not made here.
