# DisplayList

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The display list: an ordered list of drawing commands, as plain data.
It is the contract between Paint, which turns a layout tree into a display list, and Raster, which turns a display list into pixels.
Both are built against this package and its fixtures.

Not here: anything that draws, measures, shapes, decodes, or lays out.
No CoreGraphics or CoreText types, no Foundation in the sources, no dependency on any other package.
If a change needs an `import`, it belongs somewhere else.

## Contract

Exposed to other packages, all `Sendable`, `Hashable`, `Codable` values:

- `DisplayList`: the list.
  `commands`, `append(_:)`, `append(contentsOf:)`, `reserveCapacity(_:)`.
- `Command`: one step.
  Drawing: `fillRectangle`, `fillRoundedRectangle`, `fillGradient`, `drawBorder`, `drawBoxShadow`, `drawGlyphRun`, `drawTextShadow`, `drawImage`.
  State: `pushClip`, `pushRoundedClip`, `pushGlyphClip` (the union of glyph runs' outlines, for `background-clip: text`), `popClip`, `pushTransform`, `popTransform`, `pushOpacity`, `popOpacity`.
- Geometry: `Point`, `Size`, `Rectangle`, `RoundedRectangle` (with the shape a shadow's spread gives it, `spread(by:)`), `AffineTransform`.
- Color: `Color`, `ColorSpace`.
- Borders: `Border`, `BorderEdge`, `BorderStyle`.
- Text: `GlyphRun`, `Glyph`, `Font`, `FontSource`, `FontVariation`, `FontIdentifier`.
- Images: `ImageIdentifier`.
- Gradients: `Gradient` (`linear` from a start point to an end point, `radial` out to an ellipse's radii, `conic` around a center from a start angle in CSS degrees) and `GradientStop` (offset from 0 to 1 and color).
  Interpolation is of premultiplied sRGB components; past the first and last stops their colors continue.
- Shadows: `BoxShadow` (a box's outer or inner shadow, without the box: the box, offset, CSS blur radius, spread, color) and `TextShadow` (a glyph run's shadow, without the glyphs).

Consumed from other packages: nothing.

Rules every producer and consumer can rely on:

- Coordinates are CSS pixels, origin top-left, `y` down.
  Device pixels are the consumer's business: it is told a scale factor, the list is not.
- Commands draw in order, each over the ones before.
- Pushes and pops nest like brackets.
  A producer closes every push with the pop of the same kind.
  A consumer must not crash on a list that does not: it ignores a pop with nothing open, lets a pop close whatever is innermost, and closes what is left open at the end.
- A consumer skips a `drawImage` or `drawGlyphRun` whose identifier or font it cannot resolve.
  It draws nothing for it and carries on.
- The list has no size.
  Whoever draws it chooses the surface.

### Using these types next to SwiftUI

`Color`, `Font`, `Rectangle`, and `RoundedRectangle` are also names in SwiftUI.
A file that imports both sees two of each.
`DisplayList.Color` does not pick one, because inside such a file `DisplayList` means the type, not the module.
Write the module selector instead: `DisplayList::Color`, `DisplayList::Size`.
Raster's `DisplayListView` does this.

## JSON

Every type uses the `Codable` conformance the compiler synthesizes, so the JSON is the Swift declaration read aloud: a struct is an object keyed by property name, a command is an object with one key (the case name) whose value is an object keyed by the case's labels, and a command without values is `{ "popClip": {} }`.
`ImageIdentifier` and `FontIdentifier` are bare numbers.
`ColorSpace` and `BorderStyle` are strings.
Every key is required.
`Tests/Fixtures/every-command.json` shows each command once and `EveryCommandTests` pins it.

## Fixtures

`Tests/Fixtures/*.json`, each a `DisplayList` drawn for a surface 400 CSS pixels wide and 200 tall, starting with a white background:

- `boxes.json`: backgrounds; a border with four different widths and colors; a rounded fill with a rounded border; a fill with elliptical corners; dashed, dotted, and double sides with one side absent; two translucent fills that overlap.
- `clips-and-transforms.json`: a rounded clip inside a rectangular clip; a rotation and scale inside a translation; an opacity group whose two fills overlap; a clip inside a scale; a fill rotated by 30 degrees.
- `every-command.json`: one of each command, values chosen to be told apart, not to look like anything.
- `gradients.json`: a linear gradient left to right, a hard stop across a diagonal, a fade from red to transparent over white, an elliptical radial gradient, and a conic gradient around four colors starting at the top.
- `shadows.json`: an outer blurred shadow under a box, an unblurred spread around a rounded box, an inner shadow, and a text shadow under bold text.
- `synthetic-styles.json`: the first line of `text-lines.json` at 24 pixels, plain, with synthetic bold, with synthetic oblique, and with both.
- `images.json`: image 1 is 4 pixels wide and 2 tall, drawn whole and then cropped to its right half.
  Image 2 is deliberately one the consumer has not been given.
- `text-lines.json`: six lines of text in Helvetica, Helvetica Bold, Courier, and Times New Roman Italic, fonts that ship with every macOS and iOS.

The first four are written by hand.
The glyph identifiers and advances in `text-lines.json` cannot be: they came from CoreText (`CTFontGetGlyphsForCharacters`, `CTFontGetAdvancesForGlyphs`, no kerning or ligatures) on macOS 27.2, with positions rounded to a thousandth of a pixel.
If a system font's glyph order ever changes, that file needs regenerating and Raster's reference images with it.

Other packages read these by relative path (`../DisplayList/Tests/Fixtures/`).
Changing a fixture changes Raster's reference images: do both in one PR.

## Conformance

There is no upstream suite for a display list; it is this project's own format.
The tests are instead:

- `EveryCommandTests`: `every-command.json` decodes to exactly the values built in Swift, which pins the JSON shape of each command.
- `FixtureTests`: every fixture decodes, survives encoding and decoding, and closes every push with its own pop; and every file in the folder is covered.
- `DisplayListTests`: building a list, and that a `Command` stays small.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
