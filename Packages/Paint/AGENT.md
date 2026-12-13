# Paint

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

Turns Layout's fragment tree, with the styled tree it was laid out from, into a `DisplayList`: what to draw, in what order, where, and in what color. It decides painting order (CSS 2 appendix E), stacking contexts, clips, opacity groups, the canvas background, and pixel snapping.

Not here: layout (Layout), the cascade (Style), drawing pixels (Raster), scrolling, hit testing, layers for compositing, and invalidation. Paint is a pure function of the two trees and the scale.

## Contract

Consumed: `FragmentTree`, `Fragment`, `BoxFragment`, `LineFragment`, `TextFragment`, `EdgeSizes` from `Layout`; `StyledTree`, `ComputedStyle`, and its value types from `StyleOutput`; every command and value type of `DisplayList`; `FontResolver`, `FontRequest`, `TextShaper`, and `ShapedRun.glyphRun(origin:color:)` from `Typesetting`.

Exposed:

- `DocumentPainter`: `DocumentPainter(styledTree:textShaper:canvasColor:scale:selection:).displayList(for: FragmentTree) -> DisplayList`. `textShaper` defaults to `SystemGlyphRunShaper()`, `canvasColor` to white, `scale` (device pixels per CSS pixel) to 1, `selection` to none. `Sendable`.
- `TextSelectionHighlight`: selected text to highlight, `ranges` (for each styled text node, a range of UTF-16 offsets into its text) and `color`.
- `GlyphRunShaping`: the protocol for turning a text fragment's text into glyph runs, `glyphRuns(of:style:origin:color:)`.
- `SystemGlyphRunShaper`: the conformer that uses the system's fonts through Typesetting.

What Raster can rely on:

- The list starts with one `fillRectangle` of the canvas: from the origin to the larger of the viewport and the root's border box. Nothing outside that is painted except content that overflows it.
- Every push is closed by the pop of its kind, and no push is followed directly by its own pop.
- Rectangles of backgrounds, borders, and clips have their edges on whole device pixels for the `scale` the painter was given (see Decisions).

## What is painted

In the order of [CSS 2, appendix E.2](https://drafts.csswg.org/css2/#painting-order), for each stacking context: its background and border; child stacking contexts with negative `z-index`; backgrounds and borders of in-flow, non-positioned block-level descendants in tree order; non-positioned floats in tree order, each whole, as if it were a stacking context; inline content line by line (each inline box piece's background and border, then what is inside it; an inline-block whole, as if it were a stacking context); positioned descendants and level-0 stacking contexts in tree order; child stacking contexts with positive `z-index`.

- Canvas: the root's background, or the body's when the root has neither a color nor an image (CSS Backgrounds 3, section 2.11). That element's own box then paints no background; its images are positioned in its own box and repeat over the whole canvas.
- Backgrounds: `background-color` within the bottom layer's `background-clip` box (a `fillRoundedRectangle` when the box has rounded corners and the clip is the border box), then each image layer from the bottom up (`BackgroundImagePainter`): the layer lists repeated to the number of images, the image looked up in the styled tree's loaded images (`StyledTree.image(for:)`; one not loaded draws nothing), sized by `background-size` (`BackgroundTileSize`, `round` included), placed by `background-position` in the `background-origin` box, and repeated (`BackgroundTiling`: `repeat`, `round`, `space`, `no-repeat`) as `drawImage` commands inside a `pushClip` of the `background-clip` box. At most 2000 copies per axis. A gradient layer (`LayerSource.gradient`) has the positioning area as its natural size and draws each copy as a `fillGradient` whose geometry `GradientGeometry` works out for that copy's rectangle (CSS Images 3 and 4): the gradient line through the center at the angle, or toward a corner so its middle line meets the other two corners; the ending shape from `RadialSize`; stops fixed up as section 3.5.3 says (`GradientStopList`), repeated end to end for the repeating forms, and the line's ends moved to stops past them.
- Rounded corners (CSS Backgrounds 3, section 5): `CornerRadii` resolves each corner's percentages against the snapped border box and scales all of them down when adjacent ones overlap (section 5.5). The background and the border's outline use them; an `overflow` clip on both axes is a `pushRoundedClip` of the padding box with the radii less the border widths (section 5.2), and the clips pushed again for a positioned descendant are the same commands.
- Shadows (CSS Backgrounds 3, section 6.1; CSS Text Decoration 3, section 4): a box's outer `box-shadow`s are `drawBoxShadow` commands around its border box right before its background, its inner ones around its padding box after its background images and before the border; a text fragment's `text-shadow`s are `drawTextShadow` commands for its glyph runs before its decorations and glyphs. Each list is painted last shadow first, so the first is on top; `currentcolor` is the element's `color`.
- Borders: one `drawBorder` per box (or inline box piece) with widths from the fragment and colors (with `currentcolor` resolved) and line styles from the style. `none` and `hidden` are a width of 0. A border none of whose sides draws is left out.
- Text: each text fragment shaped again in its parent element's font and drawn in its `color`, with its origin at the fragment's left edge and `baseline` below its top. Fragments of only spaces and tabs are skipped. Runs from fallback fonts follow each other by their advances. A fragment with an odd bidi level (`isRightToLeft`) is shaped right to left, so its logical-order text comes out in visual order with Arabic joined and mirrored characters mirrored (`GlyphRunShaping.glyphRuns(of:style:origin:color:direction:)`, whose default for shapers without a direction is left to right).
- Text decorations (CSS Text Decoration 3 and 4): each text fragment takes the decorations of its element and of the ancestors they propagate from, stopping after an atomic inline, a float, or an absolutely positioned box (`TextDecorationPainter`). Each decorating box draws in its own `text-decoration-color` (`currentcolor` its own `color`), style, and thickness (`auto` and `from-font` the font's underline thickness, at least one device pixel), from its own font's metrics (`GlyphRunShaping.fontMetrics(of:)`): underlines at the font's underline position moved by `text-underline-offset`, overlines at the ascent, line-throughs at half the x-height, across the whole fragment, spaces included. Underlines and overlines are painted before the text, line-throughs after, outer boxes' first. `solid` is a `fillRectangle`, `double` two, `dotted` and `dashed` a `drawBorder` with only its top side.
- Selected text: with a `TextSelectionHighlight`, a `fillRectangle` in its color right before each text fragment that holds selected text, spanning the selected characters (from the fragment's caret positions, so right-to-left text is right) and the line box's height, snapped like a background. Selected spaces are highlighted too.
- Images: a box whose node has `replacedContent` with an image gets one `drawImage` of the whole image (its pixel size, or its natural size when the pixel size is not given) into its content box, snapped like a background, after its background and border: in step 7 for a block-level one, in its place on the line for an inline one, with its float or layer otherwise. An image not loaded draws nothing; its box still paints its background and border.
- `visibility: hidden` and `collapse`: the box paints nothing of its own; its descendants still paint if they are visible.
- `opacity` below 1: a stacking context in a `pushOpacity` group.
- Stacking contexts: the root, a positioned box with an integer `z-index`, `position: fixed` or `sticky`, `opacity` below 1, paint or layout containment. A positioned box with `z-index: auto` is painted in step 8 and leaves its positioned descendants to the parent stacking context.
- `overflow` other than `visible` on a block container or inline-block: its descendants are clipped to its padding box. With `clip` on one axis and `visible` on the other, only one axis is clipped. A positioned descendant painted later gets the clips of the boxes between it and its stacking context pushed again.
- Paint containment (`contain: paint`, `content`, `strict`; CSS Containment 2, section 3.5): the box clips its descendants as `overflow: clip` on both axes would (to the padding box, rounded by its corners; the root too) and is a stacking context at level 0. It does nothing on an inline box or an internal table box other than a cell (`PaintContainment`, `ContainableBox`).
- Layout containment (`contain: layout`, `content`, `strict`; CSS Containment 2, section 3.3): the box is a stacking context at level 0 and clips nothing, on the same boxes as paint containment (`LayoutContainment`).
- Absolute and fixed positioning: Layout places each such box as a child of its containing block's fragment (the root's for a fixed box, which is then at its place in the viewport, since nothing scrolls), so the boxes between it and its stacking context are its containing block chain, and those are the clips it gets.

Not painted yet, and what is missing for it:

- Box shadows follow square corners, even on a box with `border-radius` (#546).
- Rounded corners on a piece of a broken inline box: each piece is rounded as if it were the whole box (`box-decoration-break: slice` would round only the ends).
- Gradients: interpolation color spaces and hints; a repeating radial gradient whose first copy starts before the center draws the center in its last color before it.
- Background images: `background-attachment: fixed` and `local`, clipping to rounded corners (and a background color clipped to the padding or content box of a box with rounded corners is drawn square), and one `drawImage` per copy rather than a tiling command.
- Outlines, `transform`, `filter`, `clip-path`: none are in `StyleOutput`'s computed style.
- `object-fit`, `object-position`, and `image-rendering`: not in the computed style, so an image fills its content box with the rasterizer's default scaling.
- Text decorations: a `wavy` line is drawn straight; hanging spaces at the end of a line are decorated with the rest of its fragment; `text-underline-position` and skipping ink are not done.
- Sticky positioning: Layout lays sticky boxes out as static, since nothing scrolls.
- The root's and the body's `overflow` propagate to the viewport (CSS Overflow 3, section 3.3); the viewport is the surface, so the root's `overflow` clips nothing (its paint containment does) and the body's `overflow` clips the body as if it were any box.
- Scroll containers (`overflow: scroll` and `auto`) are clipped but not scrollable, and draw no scroll bars.

## Conformance

Painting is defined by web-platform-tests reference tests (`css/CSS2/zindex`, `css/css-backgrounds`, `css/css-color` for `opacity`), which need the whole pipeline to run. Until then:

- `CanvasTests`, `BoxDecorationTests`, `PaintOrderTests`, `TextTests`: rules, each on a fragment tree built in the test, compared command for command.
- `FragmentTreeFixtureTests`: every fragment tree in `../Layout/Tests/Fixtures/fragment-trees/`, painted with the styled tree of the same name from `../StyleOutput/Tests/Fixtures/`, must give the display list in `Tests/Fixtures/display-lists/` of the same name. `RECORD_FIXTURES=1 script/test` writes what Paint produces over the expected files; read every changed command before committing. A new fragment tree in Layout fails `everyExpectedDisplayListHasAFragmentTree` until its display list is recorded here.
- Text in these tests is shaped by `FakeGlyphRunShaper` (in the tests): one glyph per character, one em apart, in a font named `FixedWidth`, each glyph's identifier its code point. That is how Layout's fixtures were measured, and it makes the expected lists independent of the machine's fonts. The real shaper has one test of where it puts runs; pixels from real fonts are checked by the end-to-end tool's reference images.

## Decisions

Newest first. What was chosen, what was rejected, and why.

### Paint containment is read in Paint, not turned into overflow by Style

`contain: paint` clips "as if overflow: visible was changed to overflow: clip at used value", so Paint reads `ComputedStyle.contain` where it reads `overflow` rather than Style rewriting the computed `overflow`, which would change what `getComputedStyle` reports. On the root, whose `overflow` goes to the viewport and so is `visible` at used value, paint containment still clips to the root's padding box (section 3.5's used-value rule; WPT has no reftest of it). Rejected: clipping nothing there, as the root's `overflow` does. Limits: a ruby box is not told apart, since there is no ruby display type yet; and `overflow-clip-margin` is not in the computed style, so the clip is always the padding box.

### Decorations are found by walking up from the text, and drawn per fragment

A text fragment's decorations come from walking its text node's ancestors in the styled tree, which is where the decorating boxes are, stopping where CSS stops propagation; the computed style carries only each element's own decorations (StyleOutput's decision). Each fragment draws its own pieces of the lines, so a decorated inline box broken across lines is decorated on every line without a pass of its own. Positions come from the decorating box's font, through `GlyphRunShaping.fontMetrics(of:)`, a new requirement with a default (Ahem's proportions) so other conformers keep compiling and tests stay independent of installed fonts. Rejected: lines spanning a whole inline box piece (one command per box, but a piece's rectangle is its border box, not the text's extent, and text inside it can be in other fonts); a new `DisplayList` command for decorations (a contract change for what fills and border sides already draw). Known costs: metrics are read for every decorated fragment, and a wave is drawn straight.

### The selection highlight is painted with each text fragment, as tall as its line

A highlight is a `fillRectangle` right before the selected text fragment's glyphs, so it is over the backgrounds of the boxes the text is in and under the text, and it is clipped and made transparent with the text. It is as tall as the line box, so a selection over several lines is one block of color, as in browsers; its width comes from Layout's caret positions, so Paint shapes nothing to find it. The selection is named in styled text nodes and offsets into their text, which Paint already reads; the caller turns a DOM range into that. Rejected: a separate list of highlight rectangles drawn under the whole page (the backgrounds would hide it), or over it with a blending mode (CSS Pseudo 4 paints `::selection` backgrounds under the text, and Raster has no blending modes). Not done: `::selection` styles (the computed style has none), so the color is the caller's and the text keeps its own color. A highlight painted before a fragment can sit over the overhang of the glyphs before it on the line.

### Floats are painted in their own step before Layout places them

A box whose computed `float` is not `none` is skipped by the block background and inline content walks and painted whole in step 5 of appendix E, found from `ComputedStyle.float`, so no fragment field is needed. Layout still lays floats out in flow, so today the only visible change is order where boxes overlap; when Layout floats them, Paint is already right. A float's own floats and inline content are painted with it; its positioned descendants still go to the stacking context around it.

### Paint shapes text again, through a protocol

A text fragment carries text, not glyphs (Layout's decision), so Paint shapes it in the style's font. `GlyphRunShaping` is a one-method protocol so that Paint's tests can use a fake whose glyphs are the same on every machine; `SystemGlyphRunShaper` asks Typesetting's `FontResolver` and `TextShaper`, which Layout's `TextMeasurer` measured with, so the widths agree. The `ComputedStyle` to `FontRequest` mapping is the same few lines as Layout's internal `StyledTextMeasurer.fontRequest`. Rejected: glyphs in the fragment tree (a contract change in Layout, and the fragment tree would stop being portable between machines); depending on `Typesetting`'s internal fake shaper (it is not public). Costs: each text run is shaped twice, once to measure and once to paint, and a run is shaped without its neighbors, as Layout measured it. If Layout ever keeps its shaped runs, Paint should take them.

### Text is not drawn where it is only spaces and tabs

Layout gives a preserved tab its own fragment whose text is a tab and says it draws nothing; a run of hanging spaces is the same. Such fragments are skipped rather than shaped into glyphs with no ink.

### The body is the root's first child element that has a box

The canvas takes the body's background when the root's is transparent, and CSS names the element: "the root element's first HTML BODY or XHTML body child element". The styled tree has no element names, so Paint takes the first box child of the root fragment whose node is an element child of the root. For a document the HTML parser builds, the root's element children are `head` (`display: none`, no box) and `body`, so it is right. It is wrong if script puts another displayed element before `body`, or styles `head` as displayed. Rejected: a heuristic on the styled tree alone (the second element child), which is wrong for a document without `head`. What is needed: `StyleOutput` marking the body element (a field on the tree, or the element's local name in `StyledNodeOrigin`), which also serves `overflow` propagation to the viewport.

### Box edges and baselines snap to device pixels

Raster draws exactly where the list says and leaves snapping to Paint or Layout. Paint takes the device scale and rounds each edge of a background, border box, padding box, and clip to the nearest device pixel, so a box with a fractional position (margins of 21.44 for an `h1`) still has sharp edges. Edges are rounded, not origin and size, so boxes that touch keep touching. A border side's width is the distance between the rounded outer and inner edges, so a background, its border, and its clip agree; a side may come out a device pixel wider or narrower than its used width, and a side thinner than half a device pixel may vanish. Rejected: no snapping (blurry edges on every box below a heading); snapping in Layout (Layout works in CSS pixels and knows no device); rounding to whole CSS pixels (wrong at 2x); CSS Values 4's "snap as a border width" (round widths down to whole device pixels, at least one), which is computed-value time and so belongs to Style; when Style does it, the widths reaching Paint are already whole.

### Empty clips and groups are left out

When nothing is painted between a push and its pop, both are dropped. A clip around an element with no painted content is common (every `overflow: hidden` box is clipped once in each painting step) and an empty pair costs Raster a save and restore. Rejected: deciding ahead whether a subtree paints anything, which duplicates every painting rule.

### Layers are collected first, then painted

`StackingContextBuilder` walks the fragment tree once and sorts every stacking context and positioned box into the stacking context it belongs to (negative, level 0 in tree order, positive), recording the clips between them. `LayerPainter` then paints each stacking context's normal flow in two walks (block backgrounds, then inline content) that skip layers. Rejected: one walk that emits commands per step into separate buffers and concatenates them, which cannot place a positioned box's descendants correctly when they belong to an outer stacking context.

### A clip on one axis reaches a million pixels on the other

`overflow-x: clip` with `overflow-y: visible` clips only horizontally, and the display list has only rectangular clips. The clip rectangle is the padding box widened by 1,000,000 CSS pixels each way on the unclipped axis, far past the largest surface Raster draws (16,384 device pixels). Rejected: infinite values, which CoreGraphics does not promise to handle in a clip.

### The canvas is white unless the document says otherwise

When neither the root nor the body has a background, CSS leaves the canvas to the browser; browsers paint the `Canvas` system color, white in a light color scheme. `canvasColor` lets a caller choose another (transparent, for a test of what the document itself paints).
