# StyleOutput

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

What Style produces and Layout consumes, as plain data: the computed style of one element (`ComputedStyle`) and the document as a tree of styled elements and text runs (`StyledTree`). It is the contract between the two stages. Style, Layout, and Paint are built against this package and its fixtures.

Not here: the cascade, selector matching, parsing of property values, shorthands, logical properties, custom properties, used values, or anything that needs layout. No Foundation in the sources and no dependency on any other package, in particular not on DOM, CSSParser, or Selectors. If a change needs an `import`, it belongs somewhere else.

## Contract

Exposed to other packages, all `Sendable`, `Hashable`, `Codable` values:

- `ComputedStyle`: one typed member per CSS longhand, named after the property in lowerCamelCase (`margin-top` is `marginTop`). `ComputedStyle()` and `ComputedStyle.initial` have every property at its initial value. `ComputedStyle(inheritingFrom:)` is what an element starts from before declarations apply: inherited properties from the parent, the rest initial. It is also the style of an anonymous box.
- `StyleProperty`: every property as a case whose raw value is the CSS name, with `isInherited`. Style uses it to drive inheritance; it is also the key set of a style's JSON.
- Value types, one file each in `Sources/StyleOutput/Values/`: `LengthPercentage`, `LengthPercentageOrAuto`, `PreferredSize`, `MaximumSize`, `Display` (with `DisplayOutside`, `DisplayInside`, `DisplayInternal`), `Position`, `FloatSide`, `Clear`, `BoxSizing`, `Containment` (`contain`: `"none"` or a list of `size`, `inline-size`, `layout`, `style`, `paint` in JSON; `strict` and `content` are lists too), `Overflow`, `LineStyle`, `CornerRadius`, `StyleColor`, `AbsoluteColor`, `FontFamily`, `GenericFontFamily`, `FontStyle`, `LineHeight`, `ListStylePosition`, `ListStyleType`, `TextAlign`, `TextDecorationLine`, `TextDecorationStyle`, `TextDecorationThickness`, `TextUnderlineOffset`, `Shadow`, `WhiteSpaceCollapse`, `TextWrapMode`, `WordBreak`, `OverflowWrap`, `VerticalAlign`, `Direction`, `WritingMode`, `Visibility`, `ZIndex`, `TabSize`, `LineBreak`, and for flex layout `FlexDirection`, `FlexWrap`, `FlexBasis` (`content` or a `PreferredSize`), `ContentDistribution` (`justify-content`, `align-content`), `ItemAlignment` (`align-items`, `align-self`, `justify-items`, `justify-self`), and `Gap`; for grid layout `GridTrackSize` and `TrackBreadth` (track lists are arrays, `repeat()` expanded, empty for `none`; in JSON a breadth is a length, `{ "fr": 1 }`, or a keyword, and a size may be `{ "minmax": [min, max] }` or `{ "fit-content": … }`), `GridLine` (`"auto"`, an integer, or `{ "span": 2 }`), and `GridAutoFlow`. `flexGrow` and `flexShrink` are numbers and `order` an integer. `letterSpacing` and `wordSpacing` are plain CSS pixels.
- `StyledTree`: the tree. Built with `setRoot`, `appendElement`, `appendText`; read with `root`, `count`, `kind(of:)`, `style(of:)`, `text(of:)`, `elementName(of:)`, `origin(of:)`, `parent(of:)`, `firstChild(of:)`, `nextSibling(of:)`, `children(of:)`.
- `ReplacedContent`: what a replaced element shows: `image`, `naturalWidth`, `naturalHeight`, `pixelWidth`, `pixelHeight`, `hasNaturalAspectRatio`, `naturalAspectRatio`. Set with `StyledTree.setReplacedContent(_:of:)`, read with `replacedContent(of:)`.
- `StyledNodeID`: names one node of one tree. `StyledNodeKind`: element or text. `StyledNodeOrigin` and `PseudoElement`: which document node, or which pseudo-element of it, a styled node came from.

Consumed from other packages: nothing.

### What "computed" means here

Rules Style must keep and Layout relies on:

- Lengths are CSS pixels. Font-relative and viewport-relative units are already resolved.
- Percentages stay percentages and `auto` stays `auto`. `calc()` mixing both is `LengthPercentage.calculation`. A math function with a percentage inside a part that is not linear (`min(50%, 300px)`, `clamp(10px, 5%, 40px)`) is `LengthPercentage.expression`, a `CalculationExpression` of pixels, percentages, and numbers that `resolved(against:)` evaluates; consumers that call `resolved(against:)` and `hasPercentage` need nothing else.
- `line-height` given as a number stays a number; given as a percentage it is already a length.
- `letter-spacing` and `word-spacing` are lengths: `normal` is 0 and a percentage (of the font size) is already resolved. `tab-size` is a number of spaces or a length.
- `font-weight` is a number (`bolder` and `lighter` resolved), `font-size` is pixels, `font-stretch` is a percentage.
- A border width is 0 when that border's style is `none` or `hidden`.
- `color` is never `currentcolor`. Other colors may be: `StyleColor.currentColor` is resolved by whoever uses it, with `resolved(currentColor:)`.
- `vertical-align` percentages are already lengths.
- `display` is already adjusted for floats, absolute positioning, and the root element (blockification). Layout takes it as given.
- `overflow-x` or `overflow-y` is never `visible` beside `auto`, `hidden`, or `scroll` on the other axis: it is already `auto` (CSS Overflow 3, section 3.1). `clip` is not scrollable and leaves `visible` alone. So a box scrolls in an axis exactly when that axis is neither `visible` nor `clip`.
- All properties are physical longhands. Logical properties (`margin-inline-start`) and shorthands (`margin`, `overflow`, `white-space`) are mapped by Style. `white-space` is its two longhands, `whiteSpaceCollapse` and `textWrapMode`.
- Padding and border widths are never negative.

### What goes in the tree

- The root is the root element. Every element is a node, including those with `display: none` and `display: contents`; Layout decides what makes a box.
- Text nodes carry the document's text unchanged, white space included. Layout applies `white-space`. A text node has no style of its own: `style(of:)` on it answers its parent's.
- Comments, doctypes, and processing instructions are left out.
- Generated content is spelled out as nodes, because Layout cannot run the cascade. A `::marker`, `::before`, or `::after` is an element node whose `origin` names the originating element and the pseudo-element, placed where CSS puts it (marker first, then `::before`, then the element's children, then `::after`), with its text as a text node inside carrying the same origin. Style resolves counters and `content` to that text.
- A `::marker` node is the first child of an element whose `display` is a list item (`isListItem`) and whose marker has content: its text is already the marker string (`"1. "`, `"• "`). Layout places it by the list item's `listStylePosition`: `inside` lays it out as the first inline box of the item; `outside` takes it out of flow and puts it before the start edge of the item's first line box, aligned to that line's baseline, without affecting the line (CSS Lists 3, section 3.5, and the `::marker` box of section 3.1). `listStyleType` says how the marker was made, for a layout that treats bullets and numbers differently; it is not to be turned into text again.
- An HTML element carries its local name, `elementName(of:)` (`"fieldset"`), for the rendering rules HTML gives particular elements (the anonymous content box of a `fieldset`). It is nil for a pseudo-element, an element in another namespace, and text.
- `StyledNodeOrigin.node` is a `UInt64` the builder chooses and maps back to its own node. Nothing downstream interprets it.
- A replaced element (an `<img>`) is an element node with `replacedContent(of:)`: the number of the image to draw (`ReplacedContent.image`, nil when it has not loaded) and its natural width and height in CSS pixels (nil when unknown), and its size in its own pixels when that differs (density correction), which is what Paint's source rectangle is in. Its children, if any, are not laid out. Its `width` and `height` attributes are already in its style as presentational hints. Layout sizes it from its style and natural dimensions (CSS 2, sections 10.3.2 and 10.6.2); Paint draws the image over its content box.
- A `canvas` is replaced the same way, with no image and its bitmap's size as its natural size.
- Content can have a natural size and no natural aspect ratio (`hasNaturalAspectRatio` false), as browsers' form controls do: `naturalAspectRatio` is then nil, so a control given only a `width` keeps its natural height.
- Not covered yet: other replaced elements (video, embedded documents), `::first-line` and `::first-letter` (they restyle part of a text run, so they are not nodes), and form controls.

## JSON

A computed style is an object keyed by CSS property name, and it reads like a declaration block: `{ "display": "block", "margin-top": 8, "width": { "percent": 50 } }`.

- A property that is absent has its initial value (not its parent's value: a fixture spells out inherited values on every element, as Style's output would have them). A style at its initial value is `{}`.
- A key that is not a property is an error, so a misspelled name cannot pass unseen. So is a keyword the property does not have.
- Keywords are strings spelled as CSS spells them: `"border-box"`, `"horizontal-tb"`, `"inline-block"`.
- A bare number is CSS pixels for a length (`"margin-top": 8`), and the plain number for `opacity`, `font-weight`, `font-stretch`, and `z-index`. Never a string with a unit.
- A percentage is `{ "percent": 50 }`; a `calc()` sum is `{ "pixels": 10, "percent": 50 }`; an expression is `{ "calc": { "min": [{ "percent": 50 }, 300] } }`, each function an object of one key, as `CalculationExpression`'s documentation lists. `math-functions.json` shows each.
- `line-height` is `"normal"`, `{ "number": 1.5 }`, or `{ "pixels": 24 }`; a bare number is refused because it could mean either. `tab-size` is `{ "number": 8 }` or `{ "pixels": 40 }`, for the same reason.
- A color is `{ "red": 1, "green": 0, "blue": 0, "alpha": 1 }` with components from 0 to 1, or `"currentcolor"` where the property allows it.
- `font-family` is a list: a generic family is its keyword (`"serif"`), a named family is `{ "name": "Helvetica Neue" }`.
- `font-style` is `"normal"`, `"italic"`, or `{ "oblique": 14 }`.
- `box-shadow` and `text-shadow` are lists of `Shadow`, the first on top, empty for `none`: `[{ "offsetX": 2, "offsetY": 3, "blur": 4, "spread": 1, "color": …, "isInset": true }]`, where `blur`, `spread`, `color` (`currentcolor`), and `isInset` may be left out.
- A `border-*-radius` is one length-percentage for a circular corner (`8`, `{ "percent": 50 }`), or `[horizontal, vertical]` for an elliptical one. Its percentages stay percentages: Paint resolves them against the border box.
- `text-decoration-line` is `"none"` or a list of its keywords, each once: `["underline", "line-through"]`. `text-decoration-thickness` is `"auto"`, `"from-font"`, or pixels; `text-underline-offset` is `"auto"` or pixels (their percentages are of 1em and already lengths).
- The background layer properties are lists, one value per layer, the top layer first: `background-image` is `["none"]` or holds `{ "url": "a.png", "baseURL": "https://…/style.css" }` or a gradient, `{ "linear": … }`, `{ "radial": … }`, or `{ "conic": … }`, each with its members keyed by name (`ImageGradient`); `background-position` pairs (`[[{ "percent": 50 }, 10]]`); `background-size` `"cover"`, `"contain"`, or `["auto", 10]` pairs; `background-repeat` keyword pairs (`[["repeat", "no-repeat"]]`); `background-origin` and `background-clip` box keywords.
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

A node with `text` is a text run. Any other node is an element and must have `style`; `children` may be left out, and so may `element`, its HTML local name (`"element": "fieldset"`), which fixtures give only where it matters. A replaced element has `"replaced": { "image": 1, "naturalWidth": 4, "naturalHeight": 2 }`, each key optional, `{}` for an image that has not loaded, and `"hasNaturalAspectRatio": false` for content with no natural aspect ratio (left out when it has one). Reading a file adds nodes in document order, so `StyledNodeID`s count up from 0 in the order nodes appear in the file. Layout's fixtures refer to styled nodes by that number.

`Tests/Fixtures/every-property.json` shows every property once with a value that is not its initial value, and `EveryPropertyTests` pins it.

## Fixtures

`Tests/Fixtures/*.json`, each a `StyledTree`. All are written by hand, with the values a browser's default style sheet would give (`body` margin 8, `h1` 32 pixels bold with margins of 21.44, `p` margins of 16).

- `every-property.json`: one element with every property set to something other than its initial value.
- `fieldset.json`: the styled tree of web-platform-tests' `css/css-flexbox/fieldset-as-container-justify-center.tentative.html`, every element named: a column flex `fieldset` with a `min-height` of 200 and `justify-content: center`, holding a `legend` and a 100 by 100 `div`.
- `form-controls.json`: an `input` at a `width` of 100% and a `textarea`, each replaced with a natural size (160 by 18, 160 by 36) and no natural aspect ratio.
- `generated-content.json`: a list whose items have `::marker` nodes; an inline element with `::before` and `::after`; a `display: contents` element with a block child.
- `headings-and-paragraphs.json`: `html`, a `display: none` `head`, and a `body` with two headings and three paragraphs, with the white space text nodes a real document has between them. One paragraph has a line break in its source text, one is centered.
- `images.json`: a paragraph with text around two `img` elements, one showing image 1 (natural size 4 by 2, the size of `DisplayList`'s `images.json` image 1 and `Images`' `rgba-4x2.png`) at a `width` of 40 and a `height` of 20, one not loaded at 20 by 10; then a block-level `img` showing image 1 at density 2 (natural size 2 by 1, 4 by 2 pixels) at its natural size.
- `mixed-inline.json`: a paragraph with plain text, emphasis, nested emphasis in bold, a span with border, padding, margin, and background that is long enough to wrap, and monospace text in another size and color; a block that holds text, an inline, a block, and more text (so anonymous block boxes are needed); a block with preserved white space.
- `math-functions.json`: two blocks whose sizes, margins, and paddings are each a math function with a percentage inside (`min`, `max`, `clamp`, `round`, `mod`, `rem`, `hypot`, `abs`, `sign`, products, and sums), for `CalculationExpressionTests`.
- `nested-blocks.json`: blocks without text. A fixed-width box with margin, border, and padding holding a `border-box` child with percentage width and padding and `auto` side margins, then a sibling whose margins collapse with it and whose `max-width` applies; then three nested blocks whose top margins collapse through each other.

`Tests/Fixtures/invalid/*.json` are files that must fail to decode, one mistake each.

Other packages read these by relative path (`../StyleOutput/Tests/Fixtures/`). Layout's expected fragment trees are recorded from them: change a fixture here and Layout's fixtures change in the same PR.

## Conformance

There is no upstream suite for this package: it holds data, and the behavior that produces and consumes the data is tested in Style and Layout. The tests here are:

- `EveryPropertyTests`: the JSON form of every property; that the fixture covers every `StyleProperty`; that the initial style encodes as `{}`; that `init(inheritingFrom:)` copies exactly the properties `isInherited` names.
- `FixtureTests`: every fixture decodes, survives encoding and decoding, and numbers its nodes in document order; every invalid file is refused; every file in the folders is covered.
- `ComputedStyleTests` and `StyledTreeTests`: initial values, value semantics of the shared storage, and building and reading a tree.

Initial values and "Inherited" come from each property's definition table in its specification, linked from the type or member.

## Adding a property

1. Add the value type, if it needs one, as its own file in `Values/`. A keyword-only property is a `String` enum whose raw values are the CSS keywords.
2. Add the case to `StyleProperty`, in alphabetical order, and to one of the two lists in `isInherited`.
3. Add it to the group in `Groups/` it belongs with: the stored field with its initial value, a line in `init(from:)`, a line in `encode(to:)`, and the public member on `ComputedStyle`. Keep each of those lists alphabetical. An inherited property goes in a group of inherited properties (`FontGroup`, `TextGroup`) and nowhere else, since `init(inheritingFrom:)` copies whole groups.
4. Give it a value in `every-property.json` that is not its initial value, and an expectation in `EveryPropertyTests`. `coversEveryProperty` fails until the fixture has it.

## Decisions

Newest first. What was chosen, what was rejected, and why.

### An HTML element's local name is on the node, as a string

HTML's rendering section gives some elements boxes CSS cannot describe (a `fieldset`'s anonymous content box and rendered `legend`, later `button` and `details`), so Layout needs to know which element a box is. The node carries the HTML local name, nil outside the HTML namespace, given when the element is added. Rejected: a fieldset flag (one contract change per element); a closed enum of element kinds (the same, one case at a time); the namespace too (no rendering rule needs a foreign element's name yet). Optional in JSON so existing fixtures stay valid; a fixture that leaves it out describes elements with no element-specific rendering.

### Background images are URLs in the style and loaded images on the tree

A `background-image` is an `ImageReference`: the URL as written and the URL of the stylesheet it came from, unresolved, since Style does not know the document's URL and resolving belongs with loading. Whoever builds the tree loads each reference and records it with `StyledTree.setImage(_:for:)` as a `ReplacedContent` (the image's number and natural size, the same facts an `<img>` carries), and Paint looks backgrounds up there. Rejected: resolving URLs in Style (it would need the document's base URL and a URL parser, for no gain to Layout or Paint); image numbers in the computed style (styles are shared between elements and computed before anything loads). The layer properties are lists as the cascade gives them, not padded to the number of images: CSS repeats or drops values at used-value time, which is Paint's. `background-attachment` is not here yet.

### Text decorations are the element's own, and in a group of their own

`text-decoration-line` and its partners are not inherited; CSS Text Decoration 3 instead has a box's decorations drawn across the text of its in-flow inline descendants, by the box's own color, style, and thickness. The computed style carries each element's own values, as the cascade gives them, and Paint does the propagation, since it depends on which boxes are atomic inlines, floats, or out of flow. Rejected: an "applied decorations" list computed by Style, which is not a computed value and would duplicate the layout facts Paint already reads. They are a group of their own (`DecorationGroup`), not inherited and rarely set, so most elements share the initial group. `text-underline-position` and `text-decoration-skip-ink` are not here yet.

### Percentages inside math functions are an expression tree

`LengthPercentage.expression(CalculationExpression)` carries what `pixels + percent` cannot: a percentage inside `min()`, `max()`, `clamp()`, `round()`, `mod()`, `rem()`, `hypot()`, `abs()`, or `sign()`, or a product of such parts. Every relative unit is already pixels, and every part without a percentage is already a number or a length; only the functions that need nothing but arithmetic are cases, so evaluating needs no Foundation (`CalculationArithmetic` repeats Style's rules for them). Its value is censored as a top-level calculation: NaN is 0 and an infinity is 33,554,428 pixels. Rejected: Style's `CalculationNode` itself (this package may not depend on Style, and its trigonometric functions need Foundation); resolving such values in Style against a guessed reference (wrong for every percentage that layout resolves).

### Replaced content is on the node, with an image number and natural size

A replaced element (an `<img>` today) carries a `ReplacedContent`: the number of the image to draw and its natural width and height, all optional because an image that has not loaded, or failed, is still a replaced element (HTML sizes it from its attributes). Whoever builds the tree has decoded the image already and chooses the number, as it chooses `StyledNodeOrigin.node`; Paint passes it on as `DisplayList.ImageIdentifier(rawValue:)`, and the one who rasters is given the image under it. So Layout and Paint read everything from the tree, and fixtures stay plain data. It is a field on the node, not a property of `ComputedStyle`: the cascade does not produce it, and `object-fit` and the like, which it does produce, belong in the style. `setReplacedContent(_:of:)` exists apart from `appendElement` so a builder can mark an element after the fact, and so the many callers of `appendElement` do not change.

The image's size in its own pixels is there too, when it differs from the natural size: HTML divides an image's pixels by its density (EXIF resolution now, `srcset` later) to get its natural size, while a display list's `drawImage` source rectangle is in pixels, and Paint has no other way to know them.

A form control's lack of a natural aspect ratio is a flag, `hasNaturalAspectRatio`, true unless said otherwise, and `naturalAspectRatio` honors it, so Layout needs no change to read it (issue 1223). Rejected: an optional stored ratio beside the natural size (every image would have to set it, and it could disagree with the size); a kind of content (`image`, `canvas`, `formControl`), which says more than Layout needs.

Rejected: the image's URL in the tree with a protocol Layout and Paint ask for sizes and identifiers (the way text is measured). Images, unlike text, are not measured by layout but known before it, and a protocol would make every fragment tree depend on a second input that fixtures could not show. Rejected: `DisplayList.ImageIdentifier` itself in the tree, which would give this package its first dependency. Rejected: a natural aspect ratio stored apart from the dimensions; a raster image has both dimensions, and SVG's ratio-only case can add a field when SVG comes.

### The package is `StyleOutput`, not `ComputedStyle`

The working name was `ComputedStyle`, which is also the name of the main type. `DisplayList` shows what that costs: inside any file that imports the module, `ComputedStyle.Display` would mean a member of the type, not of the module, so a name clash with another module can only be resolved with the module selector `ComputedStyle::Display`. No type here is named `StyleOutput`, so `StyleOutput.Position` always works. The name also says what the package is (what Style puts out) and leaves `Style` free for the package that does the cascade. Rejected: `StyledTree` (the same clash with the other main type), `ComputedStyles` (one letter from the type).

### Grouped, shared, copy-on-write storage behind flat members

A `ComputedStyle` is ten references to groups of properties (`BoxGroup`, `SizeGroup`, `SpacingGroup`, `BorderGroup`, `BackgroundGroup`, `DecorationGroup`, `FlexGroup`, `GridGroup`, `FontGroup`, `TextGroup`), each behind `Shared`, a small copy-on-write box. The public members are flat (`style.marginTop`) and say nothing about the groups.

Evaluated against a flat struct with one stored field per property:

- A flat struct is the simplest thing and is what the public API looks like. But every element then owns every property: hundreds of bytes each now, kilobytes at a few hundred properties, times every element, and copying a style to change one property copies all of it.
- Grouped and shared, an element that sets nothing shares all nine initial groups; a child that changes no inherited property shares its parent's two inherited groups by copying two pointers, which makes `init(inheritingFrom:)` constant time; and equality checks a pointer before it compares values. This is how WebKit (`RenderStyle`'s `StyleRareNonInheritedData` and friends), Blink (`ComputedStyle` groups), and Gecko (style structs) hold computed styles.
- The cost is one allocation when a group first differs, an indirection per read, and a class with `@unchecked Sendable` inside `Shared`. It is sound because the stored value is only written while exactly one `Shared` holds the reference.

Because the members are flat, regrouping (splitting rare properties from common ones once there are measurements) changes no caller. Rejected: exposing the groups (`style.box.display`), which would make the grouping part of the contract. Rejected: a dictionary keyed by property with type-erased values, which loses the typed members and costs a hash per read.

Inherited and non-inherited properties never share a group. That is what lets inheritance be a copy of two references, and it is why a new inherited property must go in an inherited group.

### The tree is a flat array with links; its JSON is nested

`StyledTree` stores nodes in one array, each with parent, first child, last child, and next sibling links, and `StyledNodeID` is an index into it. Rejected: a tree of values (a node holding an array of child nodes). That is the obvious shape and its `Codable` is free, but every node then costs an array allocation, walking to a parent is impossible without a second structure, and there is no cheap, stable name for a node. Layout needs that name: each fragment says which styled node it came from, and Paint goes from there to the style in one array read. The DOM package made the same choice for the same reasons, and `project/PLAN.md` lists class and value graphs as a known performance trap.

The JSON does not mirror the storage. A flat array with hand-numbered links is miserable to write and easy to get wrong, so the file is nested like the document and identifiers are assigned on reading, in document order.

`StyledNodeID.index` is public, unlike the DOM's row number, because another package's fixtures (Layout's fragment trees) must be able to name a styled node in JSON.

### Generated content is nodes in the tree

`::before`, `::after`, and `::marker` are element nodes with text children, told apart by `StyledNodeOrigin.pseudoElement`. Rejected: a `content` property on the element for Layout to expand. Layout would need the pseudo-element's own computed style, which only the cascade can produce, and counters, which need a walk of the whole document. With nodes, Layout needs no special case to lay them out. A marker still needs positioning rules of its own (`list-style-position`), which is why its origin says it is one.

### Text nodes have no style

A text node holds text and nothing else; `style(of:)` answers its parent's style. Rejected: storing a style on each text node (one more reference per text node that always equals the parent's inherited properties) and making the caller look up the parent (every caller would write the same two lines).

### A node's origin is a number, not a DOM `NodeID`

The contract may not depend on DOM, so that Layout and Paint can be built and tested without it. `StyledNodeOrigin.node` is a `UInt64` that Style fills from a `NodeID` and maps back. Rejected: a generic parameter on the tree (it would spread through every signature in Layout and Paint for a value neither reads).

### JSON keys are CSS property names, absent means initial, and unknown keys are errors

`DisplayList` uses the compiler's `Codable` everywhere and requires every key. Here that would make a fixture unwritable: 56 properties per element, most of them at their initial value, and compiler-made enum JSON such as `{ "lengthPercentage": { "_0": { "length": { "pixels": 8 } } } }`. So this package writes its own coding, and pays for it with `EveryPropertyTests`, which pins each property's form.

- Keys are the CSS names (`"margin-top"`), so a fixture reads like CSS and `StyleProperty` is both the list of properties and the coding key.
- An absent property is its initial value, and encoding leaves out initial values. Rejected: absent means inherited from the parent. Decoding a style would then depend on where it sits in a tree, and a fixture would no longer show the computed values the contract is about.
- Since absent keys are allowed, a misspelled key would be silently dropped. `UnknownKeys` makes it an error instead, for styles and for tree nodes.
- Lengths are bare numbers and keywords are bare strings; only percentages and the few values that carry something else are objects.

### Properties are physical longhands

`marginTop`, not `marginBlockStart`; `overflowX` and `overflowY`, not `overflow`. The computed style has one slot per longhand and Style maps logical properties onto physical ones using `direction` and `writing-mode`, as the cascade specifies. Rejected: storing flow-relative values, which is what a layout engine for vertical text would prefer; only `horizontal-tb` is laid out so far and the mapping can move later without changing the JSON.

### `white-space` is its two longhands

`whiteSpaceCollapse` and `textWrapMode`, as CSS Text 4 defines the shorthand. Rejected: one `WhiteSpace` enum of the CSS 2 keywords. Collapsing and wrapping are decided at different points of inline layout, and the two-property form is where the specifications are going. The doc comment on `WhiteSpaceCollapse` maps the old keywords.

### Own color type, not `DisplayList.Color`

`AbsoluteColor` has the same four fields as the display list's color, so Paint converts field for field. Rejected: depending on `DisplayList` for one struct. Style would then depend on the drawing contract, and computed colors need a wrapper anyway (`StyleColor`, for `currentcolor`). There is no color space field yet; when wide gamut arrives it is added with sRGB as the absent-key default.

### Where CSS leaves an initial value to the browser

`color` starts as opaque black (`CanvasText` in a light color scheme) and `font-family` as the generic `serif`, which is what browsers do. Border widths start at 0 because the initial style is `none` (the computed value of `medium` under `none`).

### `min-width` and `min-height` start at `auto`

As CSS Box Sizing 3 defines them, not 0 as CSS 2 did. For a block box in normal flow `auto` behaves as 0; it matters once flex and grid items exist.

### Names that differ from the CSS property

`FloatSide` for the value of `float` (the member is still `style.float`), because a type named `Float` would shadow Swift's. `LineStyle` for border styles, which is CSS's own name for the value type (`<line-style>`) and does not clash with the display list's `BorderStyle`.
