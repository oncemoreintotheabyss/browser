# Paint

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

Turns Layout's fragment tree, with the styled tree it was laid out from, into a `DisplayList`: what to draw, in what order, where, and in what color. It decides painting order (CSS 2 appendix E), stacking contexts, clips, opacity groups, the canvas background, and pixel snapping.

Not here: layout (Layout), the cascade (Style), drawing pixels (Raster), scrolling, hit testing, layers for compositing, and invalidation. Paint is a pure function of the two trees and the scale.

## Contract

Consumed: `FragmentTree`, `Fragment`, `BoxFragment`, `EdgeSizes` from `Layout`; `StyledTree`, `ComputedStyle`, and its value types from `StyleOutput`; every command and value type of `DisplayList`.

Exposed:

- `DocumentPainter`: `DocumentPainter(styledTree:canvasColor:scale:).displayList(for: FragmentTree) -> DisplayList`. `canvasColor` defaults to white, `scale` (device pixels per CSS pixel) to 1. `Sendable`.

What Raster can rely on:

- The list starts with one `fillRectangle` of the canvas: from the origin to the larger of the viewport and the root's border box. Nothing outside that is painted except content that overflows it.
- Every push is closed by the pop of its kind, and no push is followed directly by its own pop.
- Rectangles of backgrounds, borders, and clips have their edges on whole device pixels for the `scale` the painter was given (see Decisions).

## What is painted

In the order of [CSS 2, appendix E.2](https://drafts.csswg.org/css2/#painting-order), for each stacking context: its background and border; child stacking contexts with negative `z-index`; backgrounds and borders of in-flow, non-positioned block-level descendants in tree order; inline content line by line (each inline box piece's background and border, then what is inside it; an inline-block whole, as if it were a stacking context); positioned descendants and level-0 stacking contexts in tree order; child stacking contexts with positive `z-index`.

- Canvas: the root's background color, or the body's when the root's is transparent (CSS Backgrounds 3, section 2.11). That element's own box then paints no background.
- Backgrounds: `background-color` over the border box.
- Borders: one `drawBorder` per box (or inline box piece) with widths from the fragment and colors (with `currentcolor` resolved) and line styles from the style. `none` and `hidden` are a width of 0. A border none of whose sides draws is left out.
- `visibility: hidden` and `collapse`: the box paints nothing of its own; its descendants still paint if they are visible.
- `opacity` below 1: a stacking context in a `pushOpacity` group.
- Stacking contexts: the root, a positioned box with an integer `z-index`, `position: fixed` or `sticky`, `opacity` below 1. A positioned box with `z-index: auto` is painted in step 8 and leaves its positioned descendants to the parent stacking context.
- `overflow` other than `visible` on a block container or inline-block: its descendants are clipped to its padding box. With `clip` on one axis and `visible` on the other, only one axis is clipped. A positioned descendant painted later gets the clips of the boxes between it and its stacking context pushed again.

Not painted yet, and what is missing for it:

- Text: needs Layout's line and text fragments (Layout PR 185) and Typesetting's shaper.
- `border-radius`, background images, `background-clip`, `box-shadow`, outlines, `text-decoration`, `transform`, `filter`, `clip-path`: none are in `StyleOutput`'s computed style.
- Replaced elements (images): no fragment or style carries an image.
- Positioning: Layout ignores `top`, `left`, `right`, `bottom` and leaves absolute and fixed boxes in flow, so a positioned box is painted where its static position is, in its stacking order. When Layout positions them, an absolutely positioned box should only be clipped by ancestors in its containing block chain; today it gets every clipping ancestor between it and its stacking context, which is right for relative positioning only. Fixed boxes should be painted relative to the viewport.
- The root's and the body's `overflow` propagate to the viewport (CSS Overflow 3, section 3.3); the viewport is the surface, so the root clips nothing and the body's `overflow` clips the body as if it were any box.
- Scroll containers (`overflow: scroll` and `auto`) are clipped but not scrollable, and draw no scroll bars.

## Conformance

Painting is defined by web-platform-tests reference tests (`css/CSS2/zindex`, `css/css-backgrounds`, `css/css-color` for `opacity`), which need the whole pipeline to run. Until then:

- `CanvasTests`, `BoxDecorationTests`, `PaintOrderTests`: rules, each on a fragment tree built in the test, compared command for command.
- `FragmentTreeFixtureTests`: every fragment tree in `../Layout/Tests/Fixtures/fragment-trees/`, painted with the styled tree of the same name from `../StyleOutput/Tests/Fixtures/`, must give the display list in `Tests/Fixtures/display-lists/` of the same name. `RECORD_FIXTURES=1 script/test` writes what Paint produces over the expected files; read every changed command before committing.

## Decisions

Newest first. What was chosen, what was rejected, and why.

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
