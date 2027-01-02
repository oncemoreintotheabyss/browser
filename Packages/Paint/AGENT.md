# Paint

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

Turns Layout's fragment tree, with the styled tree it was laid out from, into a `DisplayList`: what to draw, in what order, where, and in what color.
It decides painting order (CSS 2 appendix E), stacking contexts, clips, opacity groups, the canvas background, and pixel snapping.

Not here: layout (Layout), the cascade (Style), drawing pixels (Raster), scrolling, hit testing, layers for compositing, and invalidation.
Paint is a pure function of the two trees and the scale.

## Contract

Consumed: `FragmentTree`, `Fragment`, `BoxFragment`, `LineFragment`, `TextFragment`, `EdgeSizes` from `Layout`; `StyledTree`, `ComputedStyle`, and its value types from `StyleOutput`; every command and value type of `DisplayList`; `FontResolver`, `FontRequest`, `TextShaper`, and `ShapedRun.glyphRun(origin:color:)` from `Typesetting`.

Exposed:

- `DocumentPainter`: `DocumentPainter(styledTree:textShaper:canvasColor:scale:selection:).displayList(for: FragmentTree) -> DisplayList`.
  `textShaper` defaults to `SystemGlyphRunShaper()`, `canvasColor` to white, `scale` (device pixels per CSS pixel) to 1, `selection` to none.
  `Sendable`.
- `TextSelectionHighlight`: selected text to highlight, `ranges` (for each styled text node, a range of UTF-16 offsets into its text) and `color`.
- `GlyphRunShaping`: the protocol for turning a text fragment's text into glyph runs, `glyphRuns(of:style:color:at:)`, the last a `TextPlacement`.
- `SystemGlyphRunShaper`: the conformer that uses the system's fonts through Typesetting.

What Raster can rely on:

- The list starts with one `fillRectangle` of the canvas: from the origin to the larger of the viewport and the root's border box.
  Nothing outside that is painted except content that overflows it.
- Every push is closed by the pop of its kind, and no push is followed directly by its own pop.
- Rectangles of backgrounds, borders, and clips have their edges on whole device pixels for the `scale` the painter was given (see Decisions).

## What is painted

In the order of [CSS 2, appendix E.2](https://drafts.csswg.org/css2/#painting-order), for each stacking context: its background and border; child stacking contexts with negative `z-index`; backgrounds and borders of in-flow, non-positioned block-level descendants in tree order, except that a table's columns and rows are painted by their cells (`LayerPainter+Table`); non-positioned floats in tree order, each whole, as if it were a stacking context; inline content line by line (each inline box piece's background and border, then what is inside it; an inline-block whole, as if it were a stacking context); positioned descendants and level-0 stacking contexts in tree order; child stacking contexts with positive `z-index`.

- Canvas: the root's background, or the body's when the root has neither a color nor an image (CSS Backgrounds 3, section 2.11).
  That element's own box then paints no background; its images are positioned in its own box and repeat over the whole canvas.
- Backgrounds: `background-color` within the bottom layer's `background-clip` box (a `fillRoundedRectangle` when the box has rounded corners), then each image layer from the bottom up (`BackgroundImagePainter`): the layer lists repeated to the number of images, the image looked up in the styled tree's loaded images (`StyledTree.image(for:)`; one not loaded draws nothing), sized by `background-size` (`BackgroundTileSize`, `round` included), placed by `background-position` in the `background-origin` box, and repeated (`BackgroundTiling`: `repeat`, `round`, `space`, `no-repeat`) as `drawImage` commands inside a clip of the `background-clip` box, a `pushRoundedClip` when its corners are round.
  At most 2000 copies per axis.
  `background-clip: border-area` (CSS Backgrounds 4) is each side of the border box outside the padding box that has a width, as up to four rectangles: a color fills them, an image layer is drawn once per rectangle inside its `pushClip`.
  `background-clip: text` is the glyphs of the box's text and its in-flow and floated descendants' (`BackgroundText`, shaped again as they are painted, absolutely positioned descendants left out): a color fills the border box, and an image layer is drawn, inside a `pushClip` of the border box and a `pushGlyphClip` of those glyphs.
  `border-area text` paints in both.
  A gradient layer (`LayerSource.gradient`) has the positioning area as its natural size and draws each copy as a `fillGradient` whose geometry `GradientGeometry` works out for that copy's rectangle (CSS Images 3 and 4): the gradient line through the center at the angle, or toward a corner so its middle line meets the other two corners; the ending shape from `RadialSize`; stops fixed up as section 3.5.3 says (`GradientStopList`), repeated end to end for the repeating forms, and the line's ends moved to stops past them.
- Rounded corners (CSS Backgrounds 3, section 5): `CornerRadii` resolves each corner's percentages against the snapped border box and scales all of them down when adjacent ones overlap (section 5.5).
  The background, the border's outline, the box's shadows, and an `<img>`'s clip to its content box use them; an `overflow` clip on both axes is a `pushRoundedClip` of the overflow clip edge with the corners of a shadow spread as far, and the clips pushed again for a positioned descendant are the same commands.
- Shadows (CSS Backgrounds 3, section 6.1; CSS Text Decoration 3, section 4): a box's outer `box-shadow`s are `drawBoxShadow` commands around its border box right before its background, its inner ones around its padding box after its background images and before the border; a text fragment's `text-shadow`s are `drawTextShadow` commands for its glyph runs before its decorations and glyphs.
  Each list is painted last shadow first, so the first is on top; `currentcolor` is the element's `color`.
- Borders: one `drawBorder` per box (or inline box piece) with widths from the fragment and colors (with `currentcolor` resolved) and line styles from the style.
  `none` and `hidden` are a width of 0.
  A border none of whose sides draws is left out.
- Text: each text fragment shaped again in its parent element's font and drawn in its `-webkit-text-fill-color` (Compat; `currentcolor` is its `color`, so a transparent fill shows a `background-clip: text` background through the glyphs), with its origin at the fragment's left edge and `baseline` below its top.
  Where `letter-spacing` or `word-spacing` applies, each glyph goes to its character's place in `TextFragment.caretPositions` (`ShapedRun+Carets`), so Layout alone says how text is spaced.
  Fragments of only spaces and tabs are skipped.
  Runs from fallback fonts follow each other by their advances.
  A fragment with an odd bidi level (`isRightToLeft`) is shaped right to left, so its logical-order text comes out in visual order with Arabic joined and mirrored characters mirrored (`TextPlacement.direction`).
- Fragments after a clamp point (`isSuppressed`) are not painted, and the `ellipsis` of the last line that shows is painted after its children, and hidden by `text-overflow` as they are.
- `text-overflow`: on a line with a `truncation`, only what is in its `VisiblePart` is painted, and its marks after it (`LayerPainter+TextOverflow`).
  Hidden characters have no glyphs, in the line and in a `background-clip: text` clip, so the ink of the last one that shows is whole.
  Highlights, decorations, and boxes that cross the edge are clipped there, and so is every positioned box on the line.
  Where the edge falls inside a ligature the font requires, the whole glyph is drawn.
- Text decorations (CSS Text Decoration 3 and 4): each text fragment takes the decorations of its element and of the ancestors they propagate from, stopping after an atomic inline, a float, or an absolutely positioned box (`TextDecorationPainter`).
  Each decorating box draws in its own `text-decoration-color` (`currentcolor` its own `color`), style, and thickness (`auto` and `from-font` the font's underline thickness, at least one device pixel), from its own font's metrics (`GlyphRunShaping.fontMetrics(of:)`): underlines at the font's underline position moved by `text-underline-offset`, overlines at the ascent, line-throughs at half the x-height, across the whole fragment, spaces included.
  Underlines and overlines are painted before the text, line-throughs after, outer boxes' first.
  `solid` is a `fillRectangle`, `double` two, `dotted` and `dashed` a `drawBorder` with only its top side.
- Selected text: with a `TextSelectionHighlight`, a `fillRectangle` in its color right before each text fragment that holds selected text, spanning the selected characters (from the fragment's caret positions, so right-to-left text is right) and the line box's height, snapped like a background.
  Selected spaces are highlighted too.
- Images: a box whose node has `replacedContent` with an image gets one `drawImage` of the whole image (its pixel size, or its natural size when the pixel size is not given), sized by `object-fit` (`ObjectSize`) and placed by `object-position` in its content box, snapped like a background and clipped to that box when it reaches outside it, after its background and border: in step 7 for a block-level one, in its place on the line for an inline one, with its float or layer otherwise.
  An image not loaded draws nothing; its box still paints its background and border.
- `visibility: hidden` and `collapse`: the box paints nothing of its own; its descendants still paint if they are visible.
- `opacity` below 1: a stacking context in a `pushOpacity` group.
- Stacking contexts: the root, a positioned box with an integer `z-index`, `position: fixed` or `sticky`, `opacity` below 1, paint or layout containment, `transform`, `scale`, or `offset-path` other than `none`.
  A positioned box with `z-index: auto` is painted in step 8 and leaves its positioned descendants to the parent stacking context.
- `transform` and `scale` (CSS Transforms 1 and 2): the box and everything in it is painted inside one `pushTransform`, about the center of its border box, inside the clips of the boxes around it and outside its own opacity group and clip (`BoxTransform`).
  A box whose matrix cannot be inverted is not painted.
  Edges are rounded to device pixels before the transform.
  A non-atomic inline box is not transformed, and the canvas is not, whatever the root's transform is.
- `offset-path` and the other `offset-*` properties (Motion Path 1): a translation that puts the box's anchor on the path and a rotation about it, inside `scale` and outside `transform` (`Motion/`, from `OffsetTransform`).
  The path is drawn in a box of the element that forms the containing block, which `StackingContextBuilder` finds from the box Layout put the fragment in; an absolutely positioned box whose containing block is a positioned inline box gets the block around that instead.
  A URL is `path("m 0 0")`, as for an element that is not a shape, since no SVG shape is drawn.
- `overflow` other than `visible` on a block container or inline-block: its descendants are clipped to its overflow clip edge, the padding edge moved by `overflow-clip-margin` (`OverflowClipEdge`; CSS Overflow 4, section 3.2).
  With `clip` on one axis and `visible` on the other, only one axis is clipped.
  A positioned descendant painted later gets the clips of the boxes between it and its stacking context pushed again.
- Paint containment (`contain: paint`, `content`, `strict`; CSS Containment 2, section 3.5): the box clips its descendants as `overflow: clip` on both axes would (to the overflow clip edge, rounded by its corners; the root too) and is a stacking context at level 0.
  It does nothing on an inline box or an internal table box other than a cell (`PaintContainment`, `ContainableBox`).
- Layout containment (`contain: layout`, `content`, `strict`; CSS Containment 2, section 3.3): the box is a stacking context at level 0 and clips nothing, on the same boxes as paint containment (`LayoutContainment`).
- Absolute and fixed positioning: Layout places each such box as a child of its containing block's fragment (the root's for a fixed box, which is then at its place in the viewport, since nothing scrolls), so the boxes between it and its stacking context are its containing block chain, and those are the clips it gets.

Not painted yet, and what is missing for it:

- Rounded corners on a piece of a broken inline box: each piece is rounded as if it were the whole box (`box-decoration-break: slice` would round only the ends).
- Gradients: interpolation color spaces and hints; a repeating radial gradient whose first copy starts before the center draws the center in its last color before it.
- Background images: `background-attachment: fixed` and `local`, and one `drawImage` per copy rather than a tiling command.
- `background-clip: border-area` follows square corners (#4293), and a translucent `border-area text` layer is painted twice where the text overlaps the border; the text clip leaves out text decorations and shadows.
- Outlines, `filter`, `clip-path`, `transform-origin` (#3524), `translate`, `rotate`, and 3D transforms (#2426): none are in `StyleOutput`'s computed style.
- A `position: fixed` box, or an absolutely positioned one, inside a transformed box that is not positioned: Layout does not make the transformed box its containing block yet (#2748), so it is painted outside the transform.
- `image-rendering`: not in the computed style, so an image is drawn with the rasterizer's default scaling.
- Text decorations: a `wavy` line is drawn straight; hanging spaces at the end of a line are decorated with the rest of its fragment; `text-underline-position` and skipping ink are not done.
- Sticky positioning: Layout lays sticky boxes out as static, since nothing scrolls.
- The root's and the body's `overflow` propagate to the viewport (CSS Overflow 3, section 3.3); the viewport is the surface, so the root's `overflow` clips nothing (its paint containment does) and the body's `overflow` clips the body as if it were any box.
- Scroll containers (`overflow: scroll` and `auto`) are clipped but not scrollable, and draw no scroll bars.

## Conformance

Painting is defined by web-platform-tests reference tests (`css/CSS2/zindex`, `css/css-backgrounds`, `css/css-color` for `opacity`), which need the whole pipeline to run.
Until then:

- `CanvasTests`, `BoxDecorationTests`, `PaintOrderTests`, `TextTests`: rules, each on a fragment tree built in the test, compared command for command.
- `FragmentTreeFixtureTests`: every fragment tree in `../Layout/Tests/Fixtures/fragment-trees/`, painted with the styled tree of the same name from `../StyleOutput/Tests/Fixtures/`, must give the display list in `Tests/Fixtures/display-lists/` of the same name.
  `RECORD_FIXTURES=1 script/test` writes what Paint produces over the expected files; read every changed command before committing.
  A new fragment tree in Layout fails `everyExpectedDisplayListHasAFragmentTree` until its display list is recorded here.
- Text in these tests is shaped by `FakeGlyphRunShaper` (in the tests): one glyph per character, one em apart, in a font named `FixedWidth`, each glyph's identifier its code point.
  That is how Layout's fixtures were measured, and it makes the expected lists independent of the machine's fonts.
  The real shaper has one test of where it puts runs; pixels from real fonts are checked by the end-to-end tool's reference images.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
