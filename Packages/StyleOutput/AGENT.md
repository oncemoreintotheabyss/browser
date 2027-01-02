# StyleOutput

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

What Style produces and Layout consumes, as plain data: the computed style of one element (`ComputedStyle`) and the document as a tree of styled elements and text runs (`StyledTree`).
It is the contract between the two stages.
Style, Layout, and Paint are built against this package and its fixtures.

Not here: the cascade, selector matching, parsing of property values, shorthands, logical properties, custom properties, used values, or anything that needs layout.
No Foundation in the sources and no dependency on any other package, in particular not on DOM, CSSParser, or Selectors.
If a change needs an `import`, it belongs somewhere else.

## Contract

Exposed to other packages, all `Sendable`, `Hashable`, `Codable` values:

- `ComputedStyle`: one typed member per CSS longhand, named after the property in lowerCamelCase (`margin-top` is `marginTop`).
  `ComputedStyle()` and `ComputedStyle.initial` have every property at its initial value.
  `ComputedStyle(inheritingFrom:)` is what an element starts from before declarations apply: inherited properties from the parent, the rest initial.
  It is also the style of an anonymous box.
- `StyleProperty`: every property as a case whose raw value is the CSS name, with `isInherited`.
  Style uses it to drive inheritance; it is also the key set of a style's JSON.
- Value types, one file each in `Sources/StyleOutput/Values/`: `LengthPercentage`, `LengthPercentageOrAuto`, `PreferredSize`, `MaximumSize`, `Display` (with `DisplayOutside`, `DisplayInside`, `DisplayInternal`), `Position`, `FloatSide`, `Clear`, `BoxSizing`, `Containment` (`contain`: `"none"` or a list of `size`, `inline-size`, `layout`, `style`, `paint` in JSON; `strict` and `content` are lists too), `ContentVisibility` (nothing skips contents yet), `Overflow`, `LineStyle`, `CornerRadius`, `StyleColor`, `AbsoluteColor`, `FontFamily`, `GenericFontFamily`, `FontStyle`, `FontVariantCaps`, `FontVariantPosition`, `FontVariantEmoji`, `FontVariantNumeric`, `FontVariantLigatures`, and `FontVariantEastAsian` (the last three `"normal"` or a list of keywords in grammar order in JSON, ligatures also `"none"`; Typesetting applies none of them yet), `LineHeight`, `ListStylePosition`, `ListStyleType`, `TextAlign`, `TextCombineUpright` (`"none"`, `"all"`, or `{ "digits": 2 }` in JSON; nothing lays out vertical text yet), `TextDecorationLine`, `TextDecorationStyle`, `TextDecorationThickness`, `TextUnderlineOffset`, `Shadow`, `WhiteSpaceCollapse`, `TextWrapMode`, `TextWrapStyle` and `WhiteSpaceTrim` (`"none"` or a list of `discard-before`, `discard-after`, `discard-inner` in JSON; nothing balances lines or trims white space yet), `WordBreak`, `OverflowWrap`, `AlignmentBaseline`, `BaselineShift` (a keyword or a length-percentage in JSON), `BaselineSource`, and `DominantBaseline` (`vertical-align` is a shorthand of the first three; nothing lays out by `dominant-baseline` yet), `Direction`, `WritingMode`, `Visibility`, `ZIndex`, `ColumnSpan`, `MaximumLines`, and `HyphenationLineLimit` (a keyword or a bare integer in JSON), `HyphenationCharacterLimits` (three integers or `"auto"` in JSON; nothing lays out columns, fragments, or hyphenates yet), `InitialLetter` (`"normal"` or `{ "size": 3, "sink": 2 }` in JSON, `drop` and `raise` already a sink; nothing lays out initial letters yet), `Scale` (`"none"` or `[x, y, z]` in JSON; nothing applies it yet), `TransformOrigin` (`[horizontal, vertical, depth]` in JSON), `TransformFunction` and `TransformMatrix` (`transform` is a list of 2D functions, empty for `none`; in JSON each is an object keyed by its name, such as `{ "rotate": 45 }`; nothing applies it yet), `TabSize`, `LineBreak`, and for flex layout `FlexDirection`, `FlexWrap`, `FlexBasis` (`content` or a `PreferredSize`), `ContentDistribution` (`justify-content`, `align-content`) and `ItemAlignment` (`align-items`, `align-self`, `justify-items`, `justify-self`), each a keyword (`ContentDistributionKeyword`, `ItemAlignmentKeyword`) with an optional `OverflowAlignment` and, for `justify-items`, `isLegacy` (`"safe flow-end"`, `"legacy left"` in JSON; `flex-start` and `flex-end` are already `flow-start` and `flow-end`; nothing applies `safe` yet), and `Gap`; for grid layout `GridTrackSize` and `TrackBreadth` (`grid-auto-columns` and `grid-auto-rows` are arrays of sizes; in JSON a breadth is a length, `{ "fr": 1 }`, or a keyword, and a size may be `{ "minmax": [min, max] }` or `{ "fit-content": … }`), `GridTrackList`, `GridTrackListComponent`, and `GridTrackRepetition` (`grid-template-columns` and `grid-template-rows` keep their line names and `repeat()`s as written, an array of sizes, `{ "names": ["a"] }`, and `{ "repeat": 2, "tracks": [...] }` with `"auto-fill"` or `"auto-fit"` for a count, empty for `none`; `sizes(autoRepetitions:)` and `lineNames(autoRepetitions:)` write the repetitions out), `GridTemplateAreas` (`"none"` or rows of names in JSON, `["head head", "side ."]`, with `namedAreas` giving each area's `GridNamedArea`), `GridLine` (`"auto"`, an integer, or `{ "span": 2 }`, and with a line name `{ "name": "a" }`, `{ "name": "a", "line": -2 }`, or `{ "name": "a", "span": 2 }`), and `GridAutoFlow`.
  `flexGrow` and `flexShrink` are numbers and `order` an integer.
  `animationDelay`, `animationDuration`, `transitionDelay`, and `transitionDuration` are lists of seconds, one per animation or transition; `animationTimingFunction` and `transitionTimingFunction` are lists of `EasingFunction` (with `StepPosition`), keywords kept as keywords; nothing runs them yet.
  `letterSpacing` and `wordSpacing` are plain CSS pixels.
  `orphans` and `widows` are integers; nothing fragments yet.
  `floodColor` and `lightingColor` are `StyleColor`s, `floodOpacity` a number from 0 to 1, and `colorInterpolationFilters` a `ColorInterpolationFilters`; nothing filters yet.
  `overflowAnchor` is an `OverflowAnchor`, `auto` or `none`; nothing anchors scrolling yet.
  `textSizeAdjust` is a `TextSizeAdjust`: `"auto"`, `"none"`, or `{ "percent": 150 }` in JSON; nothing inflates text yet.
  `textTransform` is a `TextTransform`: `"none"` or a list of its keywords in JSON; the tree's text is still the document's own, and Layout transforms it.
  `borderCollapse`, `captionSide`, `emptyCells`, and `tableLayout` are keywords (`tableLayout` a `TableLayoutMode`), and `borderSpacing` a `BorderSpacing`, `[horizontal, vertical]` in pixels in JSON.
  `mathDepth` is an integer, and `mathShift` and `mathStyle` are `MathShift` and `MathStyle`, each `normal` or `compact`; nothing lays out math yet.
  `scrollbarColor` is a `ScrollbarColor` (`"auto"` or `{ "thumb": …, "track": … }` in JSON, inherited) and `scrollbarWidth` a `ScrollbarWidth`; nothing draws scrollbars from them yet.
  `overscrollBehaviorX` and `overscrollBehaviorY` are `OverscrollBehavior`s and `overscrollContainerType` an `OverscrollContainerType`; nothing scrolls past an edge yet.
  `zoom` is a number, a percentage already converted and 0 already 1; the lengths Style gives are not scaled by it.
  Whoever needs used lengths calls `StyledTree.zoomed()`, which multiplies every length and natural size by the element's effective zoom, as Layout and Paint do with the tree they are given.
  A new property that can hold a length gets its line in `ComputedStyle+Zoom.swift` and its value in `every-property-zoomed.json`.
  The Scroll Snap properties are in `SnapGroup`: `scrollSnapType` (`"none"` or `{ "axis": "x", "strictness": "mandatory" }`), `scrollSnapAlign` (`[block, inline]`), `scrollSnapStop`, `scrollInitialTarget`, `scrollMargin*` in pixels, and `scrollPadding*` as `LengthPercentageOrAuto`; nothing snaps yet.
  `offsetAnchor` (`"auto"` or a position), `offsetDistance` (a `<length-percentage>`), `offsetPosition` (`"normal"`, `"auto"`, or a position), and `offsetRotate` (`OffsetRotate`, `{ "auto": true, "degrees": 30 }`, `reverse` already `auto` and 180 degrees more) are Motion Path's.
  `offsetPath` is an `OffsetPath`: `"none"`, or a `CoordinateBox` and what is drawn in it, an `OffsetRay`, a URL as written, a `BasicShape`, or nothing for the box's own edge.
  `BasicShape` is CSS Shapes' basic shapes with computed lengths, for `clip-path` and `shape-outside` too once they are carried: `rect()` and `xywh()` are already insets, and `path()` and `shape()` are both lists of `ShapeCommand`s.
  `fontFeatureSettings` is a list of `FontFeatureSetting` (a tag and its integer), empty for `normal`; Typesetting does not apply it yet.
  `counterIncrement`, `counterReset`, and `counterSet` are lists of `CounterChange` (a name, its integer, and whether it is `reversed()`), empty for `none`; Style resolves counters into generated text itself, so nothing downstream reads them.
- `StyledTree`: the tree.
  Built with `setRoot`, `appendElement`, `appendText`; read with `root`, `count`, `kind(of:)`, `style(of:)`, `text(of:)`, `elementName(of:)`, `origin(of:)`, `parent(of:)`, `firstChild(of:)`, `nextSibling(of:)`, `children(of:)`.
- `ReplacedContent`: what a replaced element shows: `image`, `naturalWidth`, `naturalHeight`, `pixelWidth`, `pixelHeight`, `hasNaturalAspectRatio`, `naturalAspectRatio`.
  Set with `StyledTree.setReplacedContent(_:of:)`, read with `replacedContent(of:)`.
- `TableSpan`: how many `columns` and `rows` a table cell takes (`rows` nil for every row left in its row group), or how many columns a column describes.
  Set with `StyledTree.setTableSpan(_:of:)`, read with `tableSpan(of:)`, which is one of each when nothing was said; what Layout makes of overlaps is its own.
- `StyledNodeID`: names one node of one tree.
  `StyledNodeKind`: element or text.
  `StyledNodeOrigin` and `PseudoElement`: which document node, or which pseudo-element of it, a styled node came from.

Consumed from other packages: nothing.

### What "computed" means here

Rules Style must keep and Layout relies on:

- Lengths are CSS pixels.
  Font-relative and viewport-relative units are already resolved.
- Percentages stay percentages and `auto` stays `auto`.
  `calc()` mixing both is `LengthPercentage.calculation`.
  A math function with a percentage inside a part that is not linear (`min(50%, 300px)`, `clamp(10px, 5%, 40px)`) is `LengthPercentage.expression`, a `CalculationExpression` of pixels, percentages, and numbers that `resolved(against:)` evaluates; consumers that call `resolved(against:)` and `hasPercentage` need nothing else.
- `line-height` given as a number stays a number; given as a percentage it is already a length.
- `letter-spacing` and `word-spacing` are lengths: `normal` is 0 and a percentage (of the font size) is already resolved.
  `tab-size` is a number of spaces or a length.
- `font-weight` is a number (`bolder` and `lighter` resolved), `font-size` is pixels, `font-stretch` is a percentage.
- A border width is 0 when that border's style is `none` or `hidden`.
- `color` is never `currentcolor`.
  Other colors may be: `StyleColor.currentColor` is resolved by whoever uses it, with `resolved(currentColor:)`.
- `baseline-shift` percentages stay percentages: Layout resolves them against the element's own `line-height`.
- `display` is already adjusted for floats, absolute positioning, and the root element (blockification).
  Layout takes it as given.
- `overflow-x` or `overflow-y` is never `visible` beside `auto`, `hidden`, or `scroll` on the other axis: it is already `auto` (CSS Overflow 3, section 3.1).
  `clip` is not scrollable and leaves `visible` alone.
  So a box scrolls in an axis exactly when that axis is neither `visible` nor `clip`.
- All properties are physical longhands.
  Logical properties (`margin-inline-start`) and shorthands (`margin`, `overflow`, `white-space`) are mapped by Style.
  `white-space` is its two longhands, `whiteSpaceCollapse` and `textWrapMode`.
- Padding and border widths are never negative.

### What goes in the tree

- The root is the root element.
  Every element is a node, including those with `display: none` and `display: contents`; Layout decides what makes a box.
- Text nodes carry the document's text unchanged, white space included.
  Layout applies `white-space`.
  A text node has no style of its own: `style(of:)` on it answers its parent's.
- Comments, doctypes, and processing instructions are left out.
- Generated content is spelled out as nodes, because Layout cannot run the cascade.
  A `::marker`, `::before`, or `::after` is an element node whose `origin` names the originating element and the pseudo-element, placed where CSS puts it (marker first, then `::before`, then the element's children, then `::after`), with its text as a text node inside carrying the same origin.
  Style resolves counters and `content` to that text.
- A `::marker` node is the first child of an element whose `display` is a list item (`isListItem`) and whose marker has content: its text is already the marker string (`"1. "`, `"• "`).
  Layout places it by the list item's `listStylePosition`: `inside` lays it out as the first inline box of the item; `outside` takes it out of flow and puts it before the start edge of the item's first line box, aligned to that line's baseline, without affecting the line (CSS Lists 3, section 3.5, and the `::marker` box of section 3.1).
  `listStyleType` says how the marker was made, for a layout that treats bullets and numbers differently; it is not to be turned into text again.
- An HTML element carries its local name, `elementName(of:)` (`"fieldset"`), for the rendering rules HTML gives particular elements (the anonymous content box of a `fieldset`).
  It is nil for a pseudo-element, an element in another namespace, and text.
- `StyledNodeOrigin.node` is a `UInt64` the builder chooses and maps back to its own node.
  Nothing downstream interprets it.
- A replaced element (an `<img>`) is an element node with `replacedContent(of:)`: the number of the image to draw (`ReplacedContent.image`, nil when it has not loaded) and its natural width and height in CSS pixels (nil when unknown), and its size in its own pixels when that differs (density correction), which is what Paint's source rectangle is in.
  Its children, if any, are not laid out.
  Its `width` and `height` attributes are already in its style as presentational hints.
  Layout sizes it from its style and natural dimensions (CSS 2, sections 10.3.2 and 10.6.2); Paint draws the image over its content box.
- A `canvas` is replaced the same way, with no image and its bitmap's size as its natural size.
- Content can have a natural size and no natural aspect ratio (`hasNaturalAspectRatio` false), as browsers' form controls do: `naturalAspectRatio` is then nil, so a control given only a `width` keeps its natural height.
- Not covered yet: other replaced elements (video, embedded documents), `::first-line` and `::first-letter` (they restyle part of a text run, so they are not nodes), and form controls.

## JSON

A computed style is an object keyed by CSS property name, and it reads like a declaration block: `{ "display": "block", "margin-top": 8, "width": { "percent": 50 } }`.

- A property that is absent has its initial value (not its parent's value: a fixture spells out inherited values on every element, as Style's output would have them).
  A style at its initial value is `{}`.
- A key that is not a property is an error, so a misspelled name cannot pass unseen.
  So is a keyword the property does not have.
- Keywords are strings spelled as CSS spells them: `"border-box"`, `"horizontal-tb"`, `"inline-block"`.
- A bare number is CSS pixels for a length (`"margin-top": 8`), and the plain number for `opacity`, `flood-opacity`, `font-weight`, `font-stretch`, and `z-index`.
  Never a string with a unit.
- A percentage is `{ "percent": 50 }`; a `calc()` sum is `{ "pixels": 10, "percent": 50 }`; an expression is `{ "calc": { "min": [{ "percent": 50 }, 300] } }`, each function an object of one key, as `CalculationExpression`'s documentation lists.
  `math-functions.json` shows each.
- `line-height` is `"normal"`, `{ "number": 1.5 }`, or `{ "pixels": 24 }`; a bare number is refused because it could mean either.
  `tab-size` is `{ "number": 8 }` or `{ "pixels": 40 }`, for the same reason.
- A color is `{ "red": 1, "green": 0, "blue": 0, "alpha": 1 }` with components from 0 to 1, or `"currentcolor"` where the property allows it.
  `"legacy": false` marks a color that serializes as `color(srgb …)` rather than `rgb()` (`AbsoluteColor.isLegacy`); painting ignores it.
- `font-family` is a list: a generic family is its keyword (`"serif"`), a named family is `{ "name": "Helvetica Neue" }`.
- `font-style` is `"normal"`, `"italic"`, or `{ "oblique": 14 }`.
- `box-shadow` and `text-shadow` are lists of `Shadow`, the first on top, empty for `none`: `[{ "offsetX": 2, "offsetY": 3, "blur": 4, "spread": 1, "color": …, "isInset": true }]`, where `blur`, `spread`, `color` (`currentcolor`), and `isInset` may be left out.
- A `border-*-radius` is one length-percentage for a circular corner (`8`, `{ "percent": 50 }`), or `[horizontal, vertical]` for an elliptical one.
  Its percentages stay percentages: Paint resolves them against the border box.
- `text-decoration-line` is `"none"` or a list of its keywords, each once: `["underline", "line-through"]`.
  `text-decoration-thickness` is `"auto"`, `"from-font"`, or pixels; `text-underline-offset` is `"auto"` or pixels (their percentages are of 1em and already lengths).
- `text-overflow` is `"clip"`, `"ellipsis"`, or `{ "string": "-" }` for the line's end edge, or a list of two for its left and right edges.
- `overflow-clip-margin-top` and the other three sides are an `OverflowClipMargin`: `{ "box": "content-box", "offset": 10 }`, the offset outside that box edge in pixels.
- The background layer properties are lists, one value per layer, the top layer first: `background-image` is `["none"]` or holds `{ "url": "a.png", "baseURL": "https://…/style.css" }` or a gradient, `{ "linear": … }`, `{ "radial": … }`, or `{ "conic": … }`, each with its members keyed by name (`ImageGradient`); `background-position-x` and `background-position-y` length-percentages (`[{ "percent": 50 }, 10]`, each list repeated to the number of layers on its own, as every layer list is); `background-attachment` keywords (`["scroll", "fixed"]`; nothing draws `fixed` or `local` yet); `background-size` `"cover"`, `"contain"`, or `["auto", 10]` pairs; `background-repeat` keyword pairs (`[["repeat", "no-repeat"]]`); `background-origin` box keywords (`BackgroundBox`); `background-clip` a box keyword, `"border-area"`, `"text"`, or `"border-area text"` (`BackgroundClip`, whose `box` is the box for the first three).
- `object-position` is one `BackgroundPosition` pair (`[{ "percent": 25 }, 10]`), resolved against the box less the replaced content as a background layer's is.
- `aspect-ratio` is `"auto"`, `[16, 9]`, or `{ "auto": [16, 9] }` for `auto 16 / 9`; `AspectRatio.preferredRatio(natural:)` gives the ratio to use, a degenerate one counting as `auto`.
- `object-fit` is its keywords as CSS writes them, so `"scale-down"` for `contain scale-down` and `"cover scale-down"` for the other pair.
- A tree may list the images its styles name, as loaded: `"images": [{ "reference": { "url": … }, "content": { "image": 1, "naturalWidth": 4, "naturalHeight": 2 } }]`, next to `"root"`.

A styled tree is nested the way the document is:

```json
{ "root": {
    "node": 1,
    "style": { "display": "block" },
    "children": [
      { "node": 2, "text": "Hello" },
      { "node": 1, "pseudoElement": "after", "style": {}, "children": [] }
    ]
} }
```

A node with `text` is a text run.
Any other node is an element and must have `style`; `children` may be left out, and so may `element`, its HTML local name (`"element": "fieldset"`), which fixtures give only where it matters.
A replaced element has `"replaced": { "image": 1, "naturalWidth": 4, "naturalHeight": 2 }`, each key optional, `{}` for an image that has not loaded, and `"hasNaturalAspectRatio": false` for content with no natural aspect ratio (left out when it has one).
Reading a file adds nodes in document order, so `StyledNodeID`s count up from 0 in the order nodes appear in the file.
Layout's fixtures refer to styled nodes by that number.

`Tests/Fixtures/every-property.json` shows every property once with a value that is not its initial value, and `EveryPropertyTests` pins it.

## Fixtures

`Tests/Fixtures/*.json`, each a `StyledTree`.
All are written by hand, with the values a browser's default style sheet would give (`body` margin 8, `h1` 32 pixels bold with margins of 21.44, `p` margins of 16).

- `every-property.json`: one element with every property set to something other than its initial value.
- `fieldset.json`: the styled tree of web-platform-tests' `css/css-flexbox/fieldset-as-container-justify-center.tentative.html`, every element named: a column flex `fieldset` with a `min-height` of 200 and `justify-content: center`, holding a `legend` and a 100 by 100 `div`.
- `form-controls.json`: an `input` at a `width` of 100% and a `textarea`, each replaced with a natural size (160 by 18, 160 by 36) and no natural aspect ratio.
- `generated-content.json`: a list whose items have `::marker` nodes; an inline element with `::before` and `::after`; a `display: contents` element with a block child.
- `headings-and-paragraphs.json`: `html`, a `display: none` `head`, and a `body` with two headings and three paragraphs, with the white space text nodes a real document has between them.
  One paragraph has a line break in its source text, one is centered.
- `images.json`: a paragraph with text around two `img` elements, one showing image 1 (natural size 4 by 2, the size of `DisplayList`'s `images.json` image 1 and `Images`' `rgba-4x2.png`) at a `width` of 40 and a `height` of 20, one not loaded at 20 by 10; then a block-level `img` showing image 1 at density 2 (natural size 2 by 1, 4 by 2 pixels) at its natural size.
- `mixed-inline.json`: a paragraph with plain text, emphasis, nested emphasis in bold, a span with border, padding, margin, and background that is long enough to wrap, and monospace text in another size and color; a block that holds text, an inline, a block, and more text (so anonymous block boxes are needed); a block with preserved white space.
- `math-functions.json`: two blocks whose sizes, margins, and paddings are each a math function with a percentage inside (`min`, `max`, `clamp`, `round`, `mod`, `rem`, `hypot`, `abs`, `sign`, products, and sums), for `CalculationExpressionTests`.
- `nested-blocks.json`: blocks without text.
  A fixed-width box with margin, border, and padding holding a `border-box` child with percentage width and padding and `auto` side margins, then a sibling whose margins collapse with it and whose `max-width` applies; then three nested blocks whose top margins collapse through each other.

`Tests/Fixtures/invalid/*.json` are files that must fail to decode, one mistake each.

Other packages read these by relative path (`../StyleOutput/Tests/Fixtures/`).
Layout's expected fragment trees are recorded from them: change a fixture here and Layout's fixtures change in the same PR.

## Conformance

There is no upstream suite for this package: it holds data, and the behavior that produces and consumes the data is tested in Style and Layout.
The tests here are:

- `EveryPropertyTests`: the JSON form of every property; that the fixture covers every `StyleProperty`; that the initial style encodes as `{}`; that `init(inheritingFrom:)` copies exactly the properties `isInherited` names.
- `FixtureTests`: every fixture decodes, survives encoding and decoding, and numbers its nodes in document order; every invalid file is refused; every file in the folders is covered.
- `ComputedStyleTests` and `StyledTreeTests`: initial values, value semantics of the shared storage, and building and reading a tree.

Initial values and "Inherited" come from each property's definition table in its specification, linked from the type or member.

## Adding a property

1. Add the value type, if it needs one, as its own file in `Values/`.
   A keyword-only property is a `String` enum whose raw values are the CSS keywords.
2. Add the case to `StyleProperty`, in alphabetical order, and to one of the two lists in `isInherited`.
3. Add it to the group in `Groups/` it belongs with: the stored field with its initial value, a line in `init(from:)`, a line in `encode(to:)`, and the public member on `ComputedStyle`.
   Keep each of those lists alphabetical.
   An inherited property goes in a group of inherited properties (`FontGroup`, `TextGroup`) and nowhere else, since `init(inheritingFrom:)` copies whole groups.
4. Give it a value in `every-property.json` that is not its initial value, and an expectation in `EveryPropertyTests`.
   `coversEveryProperty` fails until the fixture has it.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
