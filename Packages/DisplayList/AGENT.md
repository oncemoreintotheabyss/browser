# DisplayList

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The display list: an ordered list of drawing commands, as plain data. It is the contract between Paint, which turns a layout tree into a display list, and Raster, which turns a display list into pixels. Both are built against this package and its fixtures.

Not here: anything that draws, measures, shapes, decodes, or lays out. No CoreGraphics or CoreText types, no Foundation in the sources, no dependency on any other package. If a change needs an `import`, it belongs somewhere else.

## Contract

Exposed to other packages, all `Sendable`, `Hashable`, `Codable` values:

- `DisplayList`: the list. `commands`, `append(_:)`, `append(contentsOf:)`, `reserveCapacity(_:)`.
- `Command`: one step. Drawing: `fillRectangle`, `fillRoundedRectangle`, `fillGradient`, `drawBorder`, `drawBoxShadow`, `drawGlyphRun`, `drawTextShadow`, `drawImage`. State: `pushClip`, `pushRoundedClip`, `popClip`, `pushTransform`, `popTransform`, `pushOpacity`, `popOpacity`.
- Geometry: `Point`, `Size`, `Rectangle`, `RoundedRectangle`, `AffineTransform`.
- Color: `Color`, `ColorSpace`.
- Borders: `Border`, `BorderEdge`, `BorderStyle`.
- Text: `GlyphRun`, `Glyph`, `Font`, `FontSource`, `FontVariation`, `FontIdentifier`.
- Images: `ImageIdentifier`.
- Gradients: `Gradient` (`linear` from a start point to an end point, `radial` out to an ellipse's radii, `conic` around a center from a start angle in CSS degrees) and `GradientStop` (offset from 0 to 1 and color). Interpolation is of premultiplied sRGB components; past the first and last stops their colors continue.
- Shadows: `BoxShadow` (a box's outer or inner shadow, without the box: the box, offset, CSS blur radius, spread, color) and `TextShadow` (a glyph run's shadow, without the glyphs).

Consumed from other packages: nothing.

Rules every producer and consumer can rely on:

- Coordinates are CSS pixels, origin top-left, `y` down. Device pixels are the consumer's business: it is told a scale factor, the list is not.
- Commands draw in order, each over the ones before.
- Pushes and pops nest like brackets. A producer closes every push with the pop of the same kind. A consumer must not crash on a list that does not: it ignores a pop with nothing open, lets a pop close whatever is innermost, and closes what is left open at the end.
- A consumer skips a `drawImage` or `drawGlyphRun` whose identifier or font it cannot resolve. It draws nothing for it and carries on.
- The list has no size. Whoever draws it chooses the surface.

### Using these types next to SwiftUI

`Color`, `Font`, `Rectangle`, and `RoundedRectangle` are also names in SwiftUI. A file that imports both sees two of each. `DisplayList.Color` does not pick one, because inside such a file `DisplayList` means the type, not the module. Write the module selector instead: `DisplayList::Color`, `DisplayList::Size`. Raster's `DisplayListView` does this.

## JSON

Every type uses the `Codable` conformance the compiler synthesizes, so the JSON is the Swift declaration read aloud: a struct is an object keyed by property name, a command is an object with one key (the case name) whose value is an object keyed by the case's labels, and a command without values is `{ "popClip": {} }`. `ImageIdentifier` and `FontIdentifier` are bare numbers. `ColorSpace` and `BorderStyle` are strings. Every key is required. `Tests/Fixtures/every-command.json` shows each command once and `EveryCommandTests` pins it.

## Fixtures

`Tests/Fixtures/*.json`, each a `DisplayList` drawn for a surface 400 CSS pixels wide and 200 tall, starting with a white background:

- `boxes.json`: backgrounds; a border with four different widths and colors; a rounded fill with a rounded border; a fill with elliptical corners; dashed, dotted, and double sides with one side absent; two translucent fills that overlap.
- `clips-and-transforms.json`: a rounded clip inside a rectangular clip; a rotation and scale inside a translation; an opacity group whose two fills overlap; a clip inside a scale; a fill rotated by 30 degrees.
- `every-command.json`: one of each command, values chosen to be told apart, not to look like anything.
- `gradients.json`: a linear gradient left to right, a hard stop across a diagonal, a fade from red to transparent over white, an elliptical radial gradient, and a conic gradient around four colors starting at the top.
- `shadows.json`: an outer blurred shadow under a box, an unblurred spread around a rounded box, an inner shadow, and a text shadow under bold text.
- `synthetic-styles.json`: the first line of `text-lines.json` at 24 pixels, plain, with synthetic bold, with synthetic oblique, and with both.
- `images.json`: image 1 is 4 pixels wide and 2 tall, drawn whole and then cropped to its right half. Image 2 is deliberately one the consumer has not been given.
- `text-lines.json`: six lines of text in Helvetica, Helvetica Bold, Courier, and Times New Roman Italic, fonts that ship with every macOS and iOS.

The first four are written by hand. The glyph identifiers and advances in `text-lines.json` cannot be: they came from CoreText (`CTFontGetGlyphsForCharacters`, `CTFontGetAdvancesForGlyphs`, no kerning or ligatures) on macOS 27.2, with positions rounded to a thousandth of a pixel. If a system font's glyph order ever changes, that file needs regenerating and Raster's reference images with it.

Other packages read these by relative path (`../DisplayList/Tests/Fixtures/`). Changing a fixture changes Raster's reference images: do both in one PR.

## Conformance

There is no upstream suite for a display list; it is this project's own format. The tests are instead:

- `EveryCommandTests`: `every-command.json` decodes to exactly the values built in Swift, which pins the JSON shape of each command.
- `FixtureTests`: every fixture decodes, survives encoding and decoding, and closes every push with its own pop; and every file in the folder is covered.
- `DisplayListTests`: building a list, and that a `Command` stays small.

## Decisions

Newest first. What was chosen, what was rejected, and why.

### Shadows are commands that draw only the shadow

`drawBoxShadow` and `drawTextShadow` draw a shadow and nothing else; the box's background and the glyphs are their own commands, painted after. CSS paints a box's outer shadows under its background, its inner shadows over it and under the border, and text shadows under the text, each list with its first shadow on top, which is an order Paint can give plainly as commands. An outer shadow is only drawn outside its box, as CSS says, so a box with a transparent background does not show its own shadow through it. Rejected: a `pushShadow`/`popShadow` scope that shadows whatever is drawn inside it (CoreGraphics' model): CSS shadows are not the shadow of what is drawn (an outer box shadow is the box's shape, whether or not it has a background) and one element can have several, so a scope would need its contents drawn once per shadow.

### A gradient fills a rectangle with final geometry and stops

`fillGradient` takes a rectangle and a `Gradient` whose geometry is in the list's coordinates and whose stops are final: offsets from 0 to 1, in order. Everything CSS adds (gradient lines from angles and corners, `closest-side` and the other sizes, stop positions in lengths, missing positions, repeating gradients) is the producer's, so a rasterizer only draws. Interpolation is premultiplied sRGB, CSS's for gradients without an interpolation color space. Rejected: CSS's own gradient syntax in the list (every consumer would reimplement CSS Images); a repeat flag (a repeating gradient is its stops spread over the painted area, which Paint knows and a rasterizer would have to work out again); separate commands per kind (the clip, the stops, and the extend rules are shared). Not covered: interpolation in other color spaces and hue methods, and dithering.

### Big payloads are stored out of line, so a command is 72 bytes

`drawBorder`, `drawGlyphRun`, `fillRoundedRectangle`, and `pushRoundedClip` are `indirect` cases. Without that, every command in the array would be as big as the biggest one (a border is about 280 bytes), and a page that is mostly rectangle fills and pops would pay for it on every append. The cost is one allocation for each of the four bulky commands. `DisplayListTests.commandsAreSmall` holds the line at 80 bytes. Rejected: one struct per command behind a protocol (existentials, no synthesized `Codable`); a separate side table of payloads with indices in the commands (cheaper still, but no longer plain data a person can write by hand).

### One enum with labelled values, and the compiler's `Codable`

`Command` is an enum whose cases carry labelled values, and nothing in the package writes `init(from:)` or `encode(to:)`. The JSON then follows from the declarations and cannot drift from them. Rejected: a `"type"` key with flattened fields, and arrays for points and rectangles. Both are shorter to write by hand, but need hand-written coding for every type, which is the code most likely to be subtly wrong in a contract. Rejected: optional keys with defaults (alpha, color space, radii); a fixture that leaves things out teaches a reader less than one that spells them out.

### Separate pops for clip, transform, and opacity

Three pop commands, not one. A reader of a dumped list, or a test, can see which push a pop was meant to close, and a mismatch is detectable. A consumer may still implement all three with one stack, and the contract says what it does with a malformed list (see Contract) so that no consumer needs to trap.

### Rectangle and rounded rectangle are separate commands

`fillRectangle` and `pushClip` take a `Rectangle`; the rounded forms take a `RoundedRectangle`. Rejected: only the rounded form, with zero radii meaning square. Most boxes on most pages are square, and the square form is what keeps a command small and lets a rasterizer take its fast, pixel-exact path without inspecting radii.

### Borders are one command for the whole box

`drawBorder` carries the border box with its radii and four `BorderEdge` values (width, color, style). Rejected: one command per side. How two sides meet at a corner (the diagonal join, and the curve when there is a radius) depends on both of them, so a rasterizer needs them together. `BorderStyle` lists every CSS style that draws something from the start, since adding cases later would be a contract change for every consumer's `switch`. How a style looks (the length of a dash, the shade of a groove) is the rasterizer's choice, as CSS leaves it to the browser. `none` and `hidden` are a width of zero, not a style. Not covered yet: `border-image`, and outlines (an outline can be expressed as a second `drawBorder` on a larger box).

### A font is a PostScript name or an identifier, plus size and variation axes

A glyph run must name its font without holding a `CTFont`, because the list is `Sendable`, `Codable` data that crosses packages and may cross processes. `FontSource.installed(postScriptName:)` names a system face: the future Text package gets it from `CTFontCopyPostScriptName` and a rasterizer resolves it with `CTFontCreateWithName`. `FontSource.loaded(identifier:)` names a font loaded from data (a web font): like an image, the bytes travel beside the list in a table the consumer is given, keyed by `FontIdentifier`. `Font.variations` carries variable-font axis values, using the numeric axis tags CoreText uses, so a weight of 650 on a variable face survives the trip.

Limits, all known:

- Glyph identifiers only mean something in one exact font file. Producer and consumer must be on the same OS install, or the same font data. A display list with glyph runs is not portable between machines the way one with only rectangles is.
- The system UI font has a private PostScript name (it starts with a dot) that `CTFontCreateWithName` resolves only with a warning, so it is its own case, `FontSource.systemUI(isItalic:)`, made by its UI font type; its weight is the `wght` variation. Only the default design: CoreText has no public way to the serif, rounded, and monospaced designs (New York, SF Pro Rounded, SF Mono), which AppKit, UIKit, and SwiftUI reach through descriptor designs.
- Synthetic bold and oblique are two flags on `Font` (`syntheticBold`, `syntheticOblique`), set by whoever matched the font when the family has no such face; how much bolder and how slanted is the rasterizer's choice. They are optional in JSON, written only when true, so fonts from before them still read: an exception to "every key is required", for a pair of flags that are almost always off. No font matrix, no per-run font smoothing or hinting choice, no color-glyph palette selection, no vertical text flag. Add fields to `Font` or `GlyphRun` when Text needs them.
- No text content: the run cannot be searched, selected, or read aloud. That belongs to other trees (layout, accessibility), not to drawing.
- Rejected: a font descriptor dictionary (family, weight, traits). Matching it again in the rasterizer could pick a different face than shaping did, and then every glyph identifier is wrong.

### Glyph positions are relative to the run's origin

`GlyphRun.origin` is a point on the baseline and each `Glyph.position` is relative to it. Text can shape a run once and Paint can place it, or place it again after a scroll or a relayout that only moved it, by writing one point. Rejected: absolute positions (simpler for the rasterizer by one addition per glyph, but every move rewrites every glyph); advances in place of positions (cannot express vertical offsets from mark positioning without a second array).

### Images are an identifier and two rectangles

`drawImage` names its image with an opaque `ImageIdentifier`; pixels never enter the list. `source` is in the image's own pixels so that sprites and `object-fit` need no extra command. Not covered yet: tiling (a repeated background is many `drawImage` commands, or a future command), and the choice of scaling filter (`image-rendering`).

### Color is four `Double`s and a color space; sRGB is the only space today

`Color` holds red, green, blue, and alpha, not premultiplied, and a `ColorSpace` that has one case, `srgb`. CSS colors are sRGB unless written with `color()`, so this covers everything the first milestones can express. Wide gamut arrives as new `ColorSpace` cases (`displayP3` first) with no change to `Color`'s shape; components are `Double` and not clamped by this package, so out-of-range values for extended spaces are representable. The type is named `Color` with a `colorSpace` property so that no name has to begin with the initialism sRGB (`STYLE.md`); the case is `srgb`. Rejected: 8-bit components (cannot hold wide gamut or CSS's fractional alpha exactly); a color space on the whole list (CSS allows mixing per color); `Float` (half the size, but then every consumer converts, and a command is already under its size budget).

### Own geometry types, not `CGPoint` and `CGRect`

`Point`, `Size`, `Rectangle`, and `AffineTransform` are defined here. Rejected: CoreFoundation's `CGPoint`/`CGSize`/`CGRect`, although they are on every Apple platform and would save Raster a conversion. Reasons: their `Codable` form is nested unlabelled arrays, which is poor to write by hand; their fields are `CGFloat`, a second floating-point type in every producer; they bring `import CoreGraphics` (or Foundation) into a package whose point is to depend on nothing; and there is no `CGRect`-like rounded rectangle, so the package would mix its own types with borrowed ones anyway. The conversion in Raster is a few lines.

`Point`'s fields are `x` and `y`, with SwiftLint's `identifier_name` length rule switched off for that one file: they are the names every reader expects. `AffineTransform`'s fields are spelled out (`scaleX`, `shearY`, ...) since `a`, `b`, `c`, `d` reveal nothing; its documentation maps them to CSS `matrix()` and `CGAffineTransform`.

### The list has no size, version, or metadata

`DisplayList` is `commands` and nothing else. The surface size and scale factor are arguments to whoever draws it. Fixtures live in this repo and change in the same PR as the types, so a version number would have nothing to protect. It encodes as an object (`{ "commands": [...] }`), not a bare array, so that a field can be added later without breaking every file.
