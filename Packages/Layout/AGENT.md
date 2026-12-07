# Layout

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

Turns a styled tree into a layout tree: builds the box tree, sizes and places every box for a viewport, and hands back positioned fragments as plain data.

Not here: the cascade (Style), painting order and display lists (Paint), fonts and shaping (the text package; Layout measures text through a protocol), scrolling, hit testing, and incremental relayout. Layout is a pure function of the styled tree and the viewport.

## Contract

Consumed: `StyledTree` and `ComputedStyle` from `StyleOutput` (read its `AGENT.md` for what Style guarantees); `Point`, `Size`, `Rectangle` from `DisplayList`; and from `Typesetting`, the `TextMeasuring` protocol (`lines(of:availableWidth:)` and `metrics(of:)`) with `Paragraph`, `TextSpan`, `InlineBox`, `AtomicInline`, `ParagraphStyle` and its `WhiteSpace`, `WordBreak`, and `OverflowWrap`, the lines (`TextLine`, `LineRun`, `ShapedRun`, `LineAtomicInline`, `InlineBoxFragment`), `FontRequest`, and `FontMetrics`.

Exposed to other packages, all `Sendable`, `Hashable`, `Codable` values except `DocumentLayout` and the measuring protocol:

- `DocumentLayout`: `DocumentLayout(viewport:textMeasurer:).fragmentTree(for:)` lays out a `StyledTree`.
- `FragmentTree`: `viewport` and `root`. `dump()` gives a deterministic text form.
- `Fragment`: one node of the layout tree, an enum: `.box(BoxFragment)`, `.line(LineFragment)`, `.text(TextFragment)`. `rectangle`, `node`, and `children` read the fields every case has.
- `BoxFragment`: `kind` (`block`, `inline`, `atomicInline`), `node`, `borderBox`, `margin`, `border`, `padding`, `children`, and the derived `paddingBox` and `contentBox`.
- `LineFragment`: one line box. `rectangle` (the space the floats leave beside the line inside the block container's content box: the whole content box width when there are none), `baseline` (down from the line's top), `children`.
- `TextFragment`: a run of one text node's text on one line. `node` (the text node), `rectangle` (advance width by ascent plus descent), `baseline` (down from the rectangle's top), `text`, `bidiLevel`, `sourceOffsets` (for each UTF-16 offset into `text`, its end included, the offset into the text node's text it stands for), and `caretPositions` (for each such offset, where the caret goes, from the rectangle's left edge). For hit testing and selection: `isRightToLeft`, `sourceRange`, `sourceOffset(nearestTo:)`, and `horizontalExtent(ofSource:)`.
- `EdgeSizes`: top, right, bottom, left.

What Paint can rely on:

- Every length is CSS pixels, origin top-left, `y` down, as in `DisplayList`.
- A fragment's rectangle is relative to the top-left corner of its parent fragment's rectangle. The root's is relative to the viewport with nothing scrolled. Add up the origins on the way down to get absolute positions. (`dump()` prints absolute positions.)
- `BoxFragment.node` names the node of the `StyledTree` that was laid out. Read colors, border styles, `overflow`, `opacity`, `z-index`, `position`, and `visibility` from `styledTree.style(of: node)`. A nil `node` is an anonymous box: it paints nothing itself.
- Border widths and padding on the fragment are used values. Paint draws a border side with the fragment's width and the style's color and line style. A side with width 0 draws nothing.
- Children are in box tree order, which is document order. Paint, not Layout, sorts them into painting order (CSS 2, appendix E); `kind` and the node's style hold what that needs.
- `margin` is for inspection only. An inline box's top and bottom margins are always 0 there: they have no effect on layout.
- Fragments may overflow their parent (a child taller than a fixed-height parent, a negative margin, a word wider than its line, a hanging space). Layout does not clip.
- A block container's children are either all boxes (block-level) or all lines, plus its floats, absolutely positioned boxes, and outside marker. A line holds text, inline box pieces, and atomic inlines (`kind: atomicInline`, laid out inside like a block). An inline box's fragment holds text, inline box pieces, and atomic inlines.
- An absolutely positioned box (`position: absolute` or `fixed`) is a `kind: block` fragment that is a child of its containing block's fragment: the nearest ancestor with `position` other than `static` (the piece of an inline box the box was met in, when that ancestor is an inline box), or the root's fragment for a fixed box and for a box with no positioned ancestor. Its rectangle is relative to that parent like any other, so for a fixed box it is relative to the root's border box; nothing scrolls, so that is where it stays. It goes among that parent's children in place of where it would have been, or right after the child it would have been inside, so a block container's children may be lines and boxes together. It may overlap anything and stick out of its parent; it takes no room and moves nothing. Clip it only by its parent and the parent's ancestors.
- A list item's outside marker (its `::marker` node when `list-style-position` is `outside`) is a `kind: block` fragment for the marker's node, the first child of the item's fragment, with a line inside holding its text. It sits before the start edge of the item's first line box (after its right edge in a right-to-left item), on that line's baseline, or at the top of the item's content box when there is no line. It takes no room and may stick out of the item. Paint it as inline content, as the line it holds already says. An `inside` marker is an ordinary inline box, the item's first.
- A float is a `kind: block` fragment whose node's style has `float` other than `none`. It is a child of the fragment of the block container it is in (its containing block): among the block-level children in document order, or, in an inline formatting context, right after the line it was met on (a float inside an inline box is not a child of the inline box's fragment). Floats may overlap block-level siblings and stick out of their parent; lines never overlap them.
- An inline box broken across lines or around a block has one fragment per piece, each with the same `node`. Its left border and padding are on the first piece only, its right ones on the last; a piece's `border` and `padding` say which sides it has. Paint draws each piece's background over its border box and its borders from `border`.
- An inline box's border box is its content area (the font's ascent plus descent, around the baseline of its text) plus vertical padding and border, as CSS 2 section 10.6.1 has it; it may stick out of its line box.
- Draw a text fragment by shaping `text` in the font of `styledTree.style(of: node)` and placing the run's origin at the fragment's left edge, `baseline` below its top. Collapsed white space is gone from `text`; a preserved tab is a fragment of its own whose `text` is `"\t"` and draws nothing. Hanging spaces at the end of a line are in `text` and in the width. Fragments on a line are in visual order, left to right; a run of right-to-left text is a fragment of its own, and its `text` is in logical order, so shape it right to left (the bidirectional algorithm on the fragment's own text gives that).

## JSON

The compiler's `Codable`, as in `DisplayList`: a struct is an object keyed by property name and every key is required. `Fragment` is an object with one key naming its case: `{ "box": { ... } }`, `{ "line": { ... } }`, `{ "text": { ... } }`. `StyledNodeID` is a bare number: the node's position in document order in the styled tree, from 0. `node` is absent for an anonymous box.

## What is laid out

- Box tree: block-level and inline-level boxes from `display`; `display: none` and `display: contents`; anonymous block boxes around inline content that has block siblings; inline boxes broken around blocks inside them; no boxes for white space that would collapse away between blocks.
- Block layout: the viewport as initial containing block; width and horizontal margins (`auto`, percentages, over-constrained, both directions); `box-sizing`; `min-width` and `max-width`; `height`, `min-height`, `max-height` including percentages against definite and indefinite heights; height from content; margin collapsing.
- Inline layout: inline formatting contexts in line boxes, each a Typesetting paragraph; white space processing phases I and II for every `white-space-collapse` value, with `text-wrap-mode`; line breaking by Typesetting: the Unicode line breaking algorithm with CSS's tailorings, breaks around atomic inlines, `word-break` and `overflow-wrap` per inline box, dictionary breaks in Thai, Lao, Khmer, and Myanmar, greedy filling, and shaping and kerning across whole runs; bidirectional reordering; preserved tabs at tab stops of 8 spaces; hanging and conditionally hanging spaces; inline boxes split across lines; `line-height` with the strut, half-leading, and every `vertical-align` value; `text-align` (`justify` as `start`); lines that do not exist (section 9.4.2); inline-blocks with shrink-to-fit widths from min-content and max-content widths, aligned by their last line's baseline.
- Not yet in inline layout: justification, `unicode-bidi` (inline boxes are transparent to the bidirectional algorithm), `line-break` (not in the computed style yet), `text-indent`, `letter-spacing`, `word-spacing`, `tab-size` (not in the computed style yet), `::first-line`, East Asian segment break removal.
- Replaced elements (CSS 2, sections 10.3.2, 10.3.4, 10.3.6, 10.6.2, and 10.4's table): a styled node with `replacedContent` makes a box with no children, an atomic inline or, when its outer display type is `block` or it floats, a block-level box. Its content box comes from `width` and `height` and the natural width, height, and ratio, held within the minimum and maximum sizes (keeping the ratio when both are `auto`); a block-level one gets its margins from the block equation, so `auto` margins center it; an inline one sits with its bottom margin edge on the baseline; a block-level one keeps off floats. An image that has not loaded is 0 by 0 unless sized.
- Relative positioning (CSS 2, section 9.4.3) of blocks, inline-blocks, inline boxes, and floats: the fragment moves after layout, nothing else does.
- List markers (CSS Lists 3, sections 3.1 and 3.5): `inside` markers are the item's first inline box, as Style places them; `outside` markers are out of flow, shrink to fit their text, and sit before the start edge of the item's first line box (found through in-flow blocks at any depth), on its baseline.
- Floats (CSS 2, section 9.5): out of flow and blockified; shrink-to-fit widths (10.3.5); placed by the nine rules of 9.5.1 among blocks and in lines; line boxes shortened beside them, and moved down when what is on them does not fit; `clear` and clearance (9.5.2) on blocks and floats; boxes that establish a block formatting context (`overflow` other than `visible`, `flow-root` and the other non-flow `display` values, floats, inline-blocks, the root) keep their floats in and their border boxes off the floats outside, narrowing beside them or moving below; `auto` heights of those boxes take in their floats (10.6.7).
- Absolute and fixed positioning (CSS 2, sections 9.6, 10.1, 10.3.7, and 10.6.4): out of flow and blockified; containing blocks (a positioned block's padding box, the bounding box of a positioned inline box's first and last pieces, the initial containing block, the viewport for `fixed`); static positions in block flow and on lines; the width and height equations with `auto` insets, sizes, and margins, shrink-to-fit widths, heights from content including floats, `min-*` and `max-*` sizes, and over-constrained boxes in both directions.
- Not yet: sticky positioning (`sticky` is laid out as `static`, though it is a containing block), replaced elements positioned absolutely (sized as replaced, but placed by the equations for non-replaced boxes, so one placed by `right` or `bottom` alone is off); in grid layout, named lines and areas, `auto-fill` and `auto-fit`, implicit tracks before the explicit grid, baseline alignment, `justify-content` and `align-content` other than stretching `auto` tracks, absolutely positioned children, and `subgrid`; in table layout, `colspan` and `rowspan`, `border-spacing`, `border-collapse`, the fixed layout algorithm, columns' own widths, percentage widths on cells, captions outside the table's box, and an anonymous table around misparented rows and cells; in flex layout, baseline alignment (`baseline` is laid out as `flex-start`), absolutely positioned children of a flex container (not laid out), and `visibility: collapse`; `min-content`, `max-content`, and `fit-content` on heights (they behave as `auto` on the block axis, as CSS Box Sizing 3 allows), image markers (`list-style-image`), writing modes other than `horizontal-tb`, fragmentation.

## How the code is arranged

- `Sources/Layout/BoxTree/`: `Box`, `BoxTreeBuilder`, and `AnonymousBoxes` (the two fix-ups that leave every block container with only block-level or only inline-level children).
- `Sources/Layout/Block/`: one file per rule set. `BlockWidth` (CSS 2 sections 10.3.3 and 10.4), `BlockHeight` (10.5 and 10.7), `CollapsingMargin` (the arithmetic of 8.3.1), `MarginAdjacency` (which margins are adjoining), `FlowPosition` (where a block is in its block formatting context), `BlockFlow` (stacking children and collapsing as it goes), `BlockLayout` (ties them together; 10.6.3, 10.6.7) and `BlockContentsLayout` (a container's children: blocks and floats one under the other, or lines).
- `Sources/Layout/Float/`: `FloatContext` (the floats of one block formatting context and the space they leave), `FloatPlacement` (the nine rules of 9.5.1), `FloatQueue` (floats waiting for margins to settle), `LaidOutFloat` (a sized float and its fragment), `ProvisionalFloats` (moving fragments of floats placed after their container was done), `InlineFloats` (floats met while filling lines), `Clearance` (9.5.2), `FloatAvoidance` (boxes that establish a block formatting context beside floats).
- `Sources/Layout/Block/IntrinsicWidths.swift`: min-content and max-content widths (CSS Box Sizing 3, section 5), for shrink-to-fit.
- `Sources/Layout/Inline/`: one inline formatting context goes through, in order, `InlineContentBuilder` (flattens the box tree into an `InlineContent`: a Typesetting `Paragraph` of spans and inline boxes, what each came from, and where floats and absolutely positioned boxes are in the text; it runs `WhiteSpaceCollapsing`, phase I, and removes collapsible spaces at the start), `LineSource` and `ParagraphSlice` (Typesetting's lines, one at a time, each at its own width), `LineLeaves`, `LineTree`, and `LinePlacement` (a `TextLine` into `PlacedItem`s: text, tabs, hanging spaces, atomic inlines, and static positions, nested in inline box pieces), `VerticalAlignment` and `LineBoxBuilder` (section 10.8, `text-align`), and `FragmentPlacement` (fragments). `InlineLayout` runs them and meets floats on the line they are on. `StyledTextMeasurer` measures single strings and font extents.
- `Sources/Layout/Positioned/`: absolute and fixed positioning. `StaticPosition` (the placeholders normal flow leaves), `AbsolutePositioning` (the pass after normal flow that finds them and puts each box in its containing block), `PlaceholderSearch` and `FragmentPath` (finding and changing fragments in a finished tree), `AbsoluteBoxLayout` (one box's size and place) and `AbsoluteAxis` (the equations of 10.3.7 and 10.6.4, one axis at a time).
- `Sources/Layout/Flex/`: flex layout (CSS Flexible Box Layout 1, section 9), reached from `BlockLayout.layoutContents` when the box is a flex container. `FlexLayout` runs the steps: `prepared` items (`FlexItem`, with `ItemWidths` and `ItemHeights` for flex base sizes and automatic minimums), `FlexLines`, `FlexibleLengths`, `lineCrossSizes` (`FlexLayout+Cross`, stretching), and `FlexPlacement` with `ContentPlacement` for `justify-content` and `align-content`. `FlexAxes` maps main and cross onto the physical axes. `AnonymousBoxes.wrappingFlexItems` makes the items in the box tree; `IntrinsicWidths+Flex` gives a flex container's intrinsic widths.
- `Sources/Layout/Grid/`: grid layout (CSS Grid Layout 2, sections 8 to 12), reached from `BlockLayout.layoutContents` when the box is a grid container. `GridPlacement` (with `Span` and `Occupancy`) places items, explicitly and by auto-placement; `GridTrackSizing` sizes one axis's tracks; `GridLayout` sizes columns from items' intrinsic contributions, lays each item out at its area's width (`GridItemLayout`), sizes rows from their heights, then stretches or aligns each item; `IntrinsicWidths+Grid` gives a grid container's intrinsic widths; `AnonymousBoxes.wrappingGridItems` makes the items.
- `Sources/Layout/Table/`: table layout (CSS 2, chapter 17), reached from `BlockLayout.layoutContents` when the box is a table; its width comes from `BlockWidth.resolvedTable`. `AnonymousBoxes.fixingTable` adds the anonymous rows and cells; `TableGrid` sorts captions and rows (header group first, footer group last); `TableColumns` gives column widths by the automatic algorithm and the table's intrinsic widths; `TableLayout` and `TableRows` lay out captions, row groups, rows, and cells.
- `Sources/Layout/Fragments/`: the output types and `dump()`.
- Every algorithm carries a comment citing the section it implements and quoting the sentences it follows. Keep that up: when the code and the quote disagree, one of them is a bug.

### How margin collapsing is computed

Each block is laid out by itself and reports three things to its parent: the set of margins adjoining its top margin (its own, plus its first child's when nothing separates them, and so on down), the same for its bottom margin, and whether margins collapse through it. `BlockFlow` then walks the children in order, keeping the set of margins gathered since the last child that margins did not collapse through. A set is two numbers, the largest positive margin and the largest negative one, because that is all section 8.3.1's arithmetic needs.

With floats, a block's contents depend on where it is (a line beside a float is shorter), so each block is also told where it is before it is laid out: see the decision "Blocks know where they are in their block formatting context".

## Conformance

"Done" is defined by web-platform-tests, `css/CSS2/` and the `css/css-*` folders for the newer modules. They are reference tests: a page and a second page that must render the same. Running them needs parsing, Style, Paint, and Raster, so they cannot run yet and there is no ratchet yet. When the whole pipeline exists, the ratchet (expected failures per upstream file) belongs in whichever package runs it.

One part already runs: **web-platform-tests `css/css-flexbox` pages that check their own layout** with `check-layout-th.js` (151 of them at the pinned commit). `FlexboxConformanceTests` parses each with DocumentParser, styles it with Style (its `style` elements and the stylesheets it links to, read from the checkout by `SuiteStylesheetLoader`), lays it out at 800 by 600 with `FixedWidthTextMeasurer`, and checks every element's `data-expected-width`, `-height`, `-client-width`, `-client-height`, `-bounding-client-rect-width` and `-height`, `data-offset-x`, and `data-offset-y` as the script does (`PlacedBoxes`: `offsetLeft` and `offsetTop` from the offset parent's padding edge, or the document's origin under `body`), rounded to whole pixels. A page passes when every check holds; any other `data-expected-*` attribute fails it. The pages expected to fail are listed in `Tests/ExpectedFailures/wpt/css/css-flexbox.txt`; `LAYOUT_TIGHTEN_RATCHET=1 script/test` drops the ones that pass, `LAYOUT_WPT_VERBOSE=1` prints each failure's mismatches. 54 of 151 pass; most failures are vertical writing modes, baseline alignment, images, and scripts that change the page. Results go to the conformance report as "wpt css-flexbox" under CSS. DocumentParser, DOM, and Style are dependencies of the test target only.

For everything else, until then:

- `script/bootstrap` fetches nine folders of `css/CSS2`, four of `css/css-text`, and `css/css-lists` at a pinned commit to `Suites/wpt`, for reading.
- There is no ratchet: nothing runs wpt, so there is no pass count to hold.
- Cases are ported by hand into `Tests/Fixtures/cases/`: a styled tree as JSON (what the test's markup and style sheet compute to) and the fragment tree it must lay out to, as the text `FragmentTree.dump()` writes. Each case's `source` names the wpt commit and file, or the section of the specification it is an example of, or `own`.
- The expected geometry is exact. Everything here is arithmetic on the inputs, because every test measures text with Typesetting's fake, `FixedWidthTextMeasurer`: every character, space included, one em wide, ascent 0.8 em, descent 0.2 em, no line gap, x-height 0.8 em. Those are the numbers of Ahem, the font most wpt layout tests use, so a test written for Ahem ports with its own numbers.

## Fixtures

- `Tests/Fixtures/cases/<area>/<name>.json` and `.txt`: one case each, as above. The `.json` holds `description`, `source`, `viewport`, and `tree` (a `StyledTree`).
- `Tests/Fixtures/box-trees/<name>.json` and `.txt`: the same, but the text is the box tree (`Box.dump()`), for the rules that decide which boxes exist.
- `Tests/Fixtures/style-output-box-trees/<name>.txt`: the box trees of the StyleOutput package's fixtures.
- `Tests/Fixtures/fragment-trees/<name>.json` and `.txt`: for Paint. The fragment tree of `../StyleOutput/Tests/Fixtures/<name>.json` laid out in a viewport 800 wide and 600 tall, as JSON and as text, with text measured by `FixedWidthTextMeasurer`. So far: `generated-content`, `headings-and-paragraphs`, `mixed-inline`, `nested-blocks`. Text widths in them are Ahem's, not any real font's: Paint should draw them with whatever font it resolves and expect glyphs not to fill the boxes exactly.

Expected files are written by hand where the arithmetic is short (every case in `cases/` so far was). `RECORD_FIXTURES=1 script/test` writes what Layout produces over what was expected; read the diff before committing it, since a recorded file only proves that Layout does what it did.

Changing a fixture in StyleOutput changes files here: do both in one PR.

## Next

In the order the milestones need them:

1. `unicode-bidi`, which Typesetting takes already, once Style computes it. (`letter-spacing`, `word-spacing`, `tab-size`, and `line-break` go to Typesetting through `TextSpacing`; a preserved tab's fragment takes its width from `tab-size` too.)
2. Justification.
3. Sticky positioning, once there is scrolling.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **The "wpt css-flexbox" row's upstream total is the whole `css/css-flexbox` directory** (issue 579). The check-layout pages count one each, as the ratchet runs them, and `WPTNotRunYetTests` reports every other test file as not run yet, with its subtests counted in JavaScriptCore through the test-only dependency on `WPTSubtests` (a reftest counts one); the bootstrap fetches `common` and `resources` for it. The row went from 54 of 151 to 54 of about 2,600. Rejected: counting each check-layout page's checks as upstream's subtests, which would change the unit the ratchet passes and fails pages in.

### Grid track sizing is section 12 in a simplified form

`GridTrackSizing` keeps section 12's order (fixed sizes, intrinsic sizes from items, maximize, expand flexible tracks, stretch `auto` tracks) but not all of its detail: an item spanning several tracks shares what they lack equally (not by the spec's per-function passes), spanning items are skipped when they cross a flexible track, and `fr` sizes come from leftover space with the "too small" tracks made inflexible, or with no definite space from the largest contribution per `fr`. Rows are sized from items' heights at their final widths. As with flex and tables, the grid container is a block; only its contents are grid layout, each item a block at its area's size. Rejected: the full algorithm in one go, which needs named lines, baselines, and subgrid to be worth its size. Each gap is an issue.

### Sizing keywords resolve in `BlockWidth`, from intrinsic widths worked out once

`min-content`, `max-content`, and `fit-content` on `width`, `min-width`, and `max-width` (CSS Box Sizing 3, sections 3.1 and 5) go through `BlockWidth+SizingKeywords` wherever a width is resolved: blocks in normal flow (section 10.3.3's equation with the keyword's width, so `auto` margins center it), shrink-to-fit boxes, boxes beside floats, and absolutely positioned boxes. They are content-box widths whatever `box-sizing` says. `fit-content` is "min(max-content, max(min-content, stretch-fit))", the stretch-fit size being the containing block's width less margins (`auto` as 0), borders, and padding, or the space between the insets for an absolutely positioned box. `BlockWidth(box:…)` works the box's intrinsic widths out once, and only when shrink-to-fit or a keyword needs them, since doing so lays out its text. In intrinsic contributions a keyword counts as its own size under each constraint (`min-content` its min-content width for both, `max-content` its max-content width for both, `fit-content` like `auto`). On the block axis the keywords behave as `auto`, which section 3.1 allows for a block container in horizontal writing. Rejected: resolving the keywords in Style (they need layout), and treating them as `auto` until flexbox needed them.

### A replaced box is a box with no children, sized before anything else

A replaced element (an image) is a `Box` with `replaced` set and no children, of kind `atomicInline` or `block`, so inline layout, floats, block flow, and Paint's ordering take it as they take an inline-block or a block, and `BlockLayout.layout` sends it to `layoutReplaced` before any block container work. Its fragment is an ordinary `BoxFragment` with no children; Paint reads the image from `styledTree.replacedContent(of: node)` and draws it in the content box. Rejected: a new `BoxFragmentKind` (`replaced`): every switch over the kinds in Paint and the engine would grow a case that does what `atomicInline` or `block` already does, and the styled tree already says which nodes are replaced. Sizing is `ReplacedSize`, the arithmetic of sections 10.3.2, 10.6.2, and 10.4 alone, so it is tested without laying anything out. Not-loaded images are 0 by 0 (see `ReplacedSize.Natural`), not CSS's 300 by 150, because that is what an `img` that is still loading looks like in browsers and pages would jump twice otherwise. When a caller hands in margins already worked out (beside floats, absolutely positioned) they are kept, which places the box by its left edge: right for those beside floats, a known limit for absolutely positioned ones.

### A table is a block whose contents are rows of cells laid out as blocks

As with flex containers, the table box goes through `BlockLayout` (its width by `resolvedTable`: shrink-to-fit around its columns when `auto`, never below their minimum, centered by `auto` margins) and only its contents are table layout. Column widths are CSS 2's automatic algorithm in the form browsers share (each column's minimum and maximum from its cells' min-content and max-content contributions; a table between the sums spreads the difference by how far apart each column's are, a wider one over the maximums by proportion). Each cell is a block laid out at its column's width, then stretched to its row's height with its contents moved down for `vertical-align: middle` and `bottom`. Rows and row groups have fragments, so Paint draws their backgrounds under the cells with no change. Rejected for now: a separate table wrapper box holding captions (captions are inside the table's box, above the rows, until the wrapper is needed for `caption-side` and the table's borders), and the fixed algorithm, which needs `table-layout`. Every other gap is an issue.

### A flex container is sized as a block; its items are blocks laid out at given sizes

The flex container itself goes through `BlockLayout` like any block box (its width by section 10.3.3, its height from its contents), and only `layoutContents` branches to `FlexLayout`, so floats, margins, positioning, and shrink-to-fit around it need nothing new. Each item is a block that establishes its own formatting context (`Box.isFlexItem`), laid out by `BlockLayout.layout` at the content width (and, for a column or a stretched row item, the content height) the algorithm gives it, then moved into place; its height at a width is how its cross size (row) or content size (column) is measured. Items are laid out once at their flexed main size and again only when stretched. Sizes are content-box throughout, outer sizes adding padding, border, and margins with `auto` as 0. `start`, `end`, `left`, and `right` follow the writing direction against a reversed flex direction or `wrap-reverse`. Rejected: a second, flex-only way of laying out an item's contents, and measuring items through `IntrinsicWidths` alone (a column item's height needs real layout). Known limits, each an issue: baseline alignment, absolutely positioned children of the container, intrinsic sizes in the simple form of section 9.9.1 only.

### A text fragment says where its text came from and where its carets go

Selection names places in the DOM, and hit testing finds them from a point, so each `TextFragment` carries, for every UTF-16 offset into its `text` (end included), the offset into its text node's text (`sourceOffsets`) and the caret's distance from its left edge (`caretPositions`), and its `bidiLevel`. White space processing keeps where each kept code unit came from (`SourcedText`): a space that stands for collapsed ones comes from the first, and the offset after it is the next kept character's, so a collapsed run of spaces is selected whole. Caret positions come from the line's shaped runs (`CaretPositions`): a cluster is as wide as its glyphs' advances, and offsets inside a ligature share its width evenly; in right-to-left text they go down. A tab's are its two edges; hanging spaces share their width evenly. Rejected: shaping the fragment's text again in hit testing and in Paint (two more places that must shape exactly as Layout did, with fonts they would have to resolve again); one compressed map of the gaps instead of two arrays (smaller, but every reader would need the decoding, and a long page costs about 2 MB more as it is). The JSON fixtures in `fragment-trees/` grew the three keys; `dump()` is unchanged, so no case moved.

### An outside marker is placed after its list item is laid out

The box tree takes an outside `::marker` box out of the item's children (`Box.outsideMarkers`), so it makes no anonymous block and no line content, and is laid out as an inline-block: its width shrinks to fit, and its text (`white-space: pre` from the UA style sheet) keeps its trailing space. Once the item is laid out, `OutsideMarker` finds the first line box in it, depth first through in-flow block fragments (floats and absolutely positioned boxes skipped, by node), and puts the marker's margin box against that line's start edge with its baseline on the line's. The marker fragment is `kind: block`, not `atomicInline`, because it is not on a line, and it is the item's first child so it paints in tree order before the item's text. Rejected: an `atomicInline` at the start of the first line with a negative offset (it would change the line's height and its `text-align`), and a child of the line's own block (the marker belongs to the item, and the line may be several blocks down). CSS Lists 3 leaves the exact position to the browser; browsers put the marker's end against the line's start as here, so the space in `"• "` is the gap. With no line box, the marker goes at the top of the content box.

The StyleOutput fixture `generated-content` gave its markers no style; Style's UA style sheet gives `::marker` `white-space: pre`, so the fixture now says so, and its fragment tree here and Paint's display list moved with the markers.

### An inline formatting context is a Typesetting paragraph

Each inline formatting context is handed to Typesetting whole: a text node is a `TextSpan` (after phase I of white space processing, which stays here, because collapsing crosses inline box boundaries and Typesetting takes text as already collapsed), an inline box an `InlineBox` over its spans with its margin, border, and padding as start and end edges and its own `white-space`, `word-break`, and `overflow-wrap`, an atomic inline a span of its own, and an empty inline box one empty span. Typesetting breaks lines (UAX #14 with CSS's tailorings), reorders them (UAX #9), shapes whole runs, and places runs, atomic inlines, and box fragments; Layout reads each `TextLine` back into the items it already aligned vertically and turned into fragments (`LinePlacement`), and keeps line boxes, `vertical-align`, `text-align`, and the existence rule of section 9.4.2. Rejected: keeping Layout's own breaker and measuring words through Typesetting (breaks only at spaces, left to right, kerning lost between words).

What Typesetting leaves to Layout, and how it is done:

- Line widths beside floats. Typesetting breaks a paragraph at one width; a line beside a float has another. `LineSource` keeps the lines from one call, and when the width the floats leave changes, breaks again what is left of the paragraph from the start of the next line (`ParagraphSlice`: the span there cut, boxes that ended dropped, boxes already started without their start edge). Without floats a paragraph is broken once. Bidi is then resolved per slice, which only matters for a paragraph with floats and mixed directions.
- Floats and absolutely positioned boxes are not in the paragraph; each is a marker at a UTF-16 offset. A float is met on the line whose range holds its offset, or ends at it with no forced break (it was reached before what follows); it goes beside the line if it fits beside the content before it (spaces before it left out), and the line is broken again at the narrower width. An absolutely positioned box's static position is on the line that holds the character after it.
- Phase II at the start of the paragraph: collapsible spaces there are removed before Typesetting sees them. Later lines start after a break opportunity, which is never before a space, or after a preserved line feed, around which phase I now removes collapsible spaces (section 4.1.1, step 1).
- What a line's runs leave out: a preserved tab is a `"\t"` fragment from where the text before it ends, as wide as the tab stop rule makes it; preserved spaces hanging at the end (`pre-wrap`) are added to the text before them, so they are in `text` and the width as before; collapsible ones are gone, as they were.
- Runs of one text node at one bidi level that touch become one text fragment; a fragment's text is in logical order.

A float at the end of a line's content now follows that line, not the one before: the old breaker met a float after the last word while the line above was still open. `floats/beside-lines` changed its order for that, with the same geometry.

### Absolutely positioned boxes are placed after normal flow, through placeholders

An absolutely positioned box depends on its containing block's size, which is known only once everything in flow inside it is laid out, and on its static position, which is somewhere inside that, relative to fragments that later move (relative offsets, floats settling, `text-align`). So normal flow leaves a placeholder fragment where the box would have been, and lays out nothing else for it; when the whole tree is done, `AbsolutePositioning` finds each placeholder in document order with its absolute position and its ancestors, takes it out, lays the box out against its containing block, and inserts the fragment as a child of the containing block's fragment. Rejected: carrying static positions up through every place that sets a fragment's origin (there are many, and `ProvisionalFloats` moves fragments after the fact); laying positioned boxes out when their containing block finishes (the static position is not final until the containing block's parent places it); a child of the placeholder's parent (Paint would then clip it by ancestors outside its containing block chain).

Where the box goes among its containing block's children is its placeholder's place, or right after the child that held the placeholder, so positioned boxes stay close to tree order for painting. A box placed after a child is painted after positioned boxes later in that child: a known difference from tree order that only shows when two positioned boxes with `z-index: auto` overlap.

Static positions: a block-level box's is where the next block would go, below the margins gathered so far collapsed (not its own, which section 10.6.4 adds), or the container's content top while those margins still collapse through it; the placeholder is as wide as the container's content box, so its right edge is the static position for `right`. A box among inline content takes its place on the line at the top of the line box, whatever its `display` was before Style blockified it (the original value is not in the computed style); on a line that does not exist, at the start of the line. The direction that picks `left` or `right` for a box with both `auto` is the box's own, which it inherits from the element section 10.3.7 names unless it sets one. A positioned inline box's containing block is the bounding box of its first and last pieces' padding boxes, and the positioned box becomes a child of the piece it was met in.

Sizes are solved before places: the width (as given, between the insets, or shrink-to-fit), clamped by `max-width` and `min-width`, then the equation with that width as given, which is what section 10.4's "rules above are applied again" comes to. The same down, with the content height from laying the box out (`BlockLayout.layout(width:height:)`).

### Blocks know where they are in their block formatting context

Each block is laid out with a `FlowPosition`: the left edge of its containing block, and, instead of its top border edge (which depends on margins inside it that may collapse with its own), where the margins adjoining its top margin start and which margins they are. Its top border edge is then that start plus all of them collapsed together. A block passes the same thing on to its first child when their top margins adjoin, so the first child with a border, padding, a line, or clearance settles where every box in the chain is, in one pass. Coordinates are the block formatting context's: from the top-left corner of the border box of the box that establishes it; each such box starts its own `FloatContext` and its own coordinates, and its contents do not depend on where it is. Fragments stay relative to their parent.

Rejected: what the previous Decisions here suggested, laying a block out where its own margin would put it and again when the margins of its children turn out to move it. That lays a block out twice per level of nesting in the worst case, and gets clearance wrong, since the hypothetical position of section 9.5.2 depends on margins further up. Rejected too: Blink's approach of resolving positions lazily and abandoning layouts, which needs mutable layout state per box.

Blocks are still laid out once each, except a box that establishes a block formatting context beside floats (once more for each width it is tried at) and a block with `clear` when there are floats to clear (once more for its hypothetical position).

### Floats wait for the margins above them to settle only at the top of their container

A float met while its container's top margin still collapses with the margins inside it (nothing with a border, padding, or a line has come yet) is queued, and placed where the first such thing puts the container's top: in `<body><div style="float: left"></div><p>`, at the top of the body, below the paragraph's top margin collapsed with the body's. A float met later goes right away, below the margins gathered so far. If its container ends with the float still queued and its own top collapses with its parent's, the float stays queued for the parent; its fragment is put where it would go with nothing in the way and moved once the float is placed (`ProvisionalFloats`). A block with `clear` that would clear a queued float places it first and then always gets clearance. This is what browsers do: web-platform-tests `clear-clearance-calculation-001` and `adjoining-float-before-clearance` show both halves. CSS 2 only says how high a float may go.

### A float goes on the line it is met on if it fits beside what is there

A float in an inline formatting context goes at the top of the line it is met on when its margin box fits beside the line's content so far (its collapsible spaces left out) in the space the floats leave, or when the line is empty; otherwise it, and every float after it on that line, goes below the line. A line's width beside floats is found over the strut's height; a line that turns out taller is not checked again. A line whose content overflows the space beside a float moves down to where the next float ends and is tried again (section 9.5). Tab stops are still measured from the start of the line, not from the content edge, beside a left float.

### Boxes beside floats take margins from the containing block's edge

A box that establishes a block formatting context goes beside floats if it fits: its border box starts at the right of the left floats or at its left margin from the containing block's edge, whichever is further right, and the same on the right. So a float wider than the margin takes the margin up, as in browsers. An `auto` width narrows to the space left (within `min-width` and `max-width`); `auto` margins are 0 there. When it does not fit it moves down to where the next float ends. CSS 2 allows narrowing and leaves the rest to the browser.

### Floats are children of their containing block's fragment

A float's fragment is a child of the fragment of the block container it is in, in document order among its blocks, or after the line it was met on. Rejected: a child of the inline box it is inside (an inline box broken across lines has no one fragment to hold it, and Paint paints floats whole in their own step anyway) and a child of the line (a float is not on a line: it only shortens it). Paint finds floats from `ComputedStyle.float`, which is already how it paints them.

### Relative positioning moves the fragment, and percentages of an `auto` height are `auto`

A relatively positioned box is laid out as if it were not, and its fragment's origin moves by the offset when its parent places it (`LaidOutBlock.relativeOffset`, `InlineBoxInfo.relativeOffset`). Its children are relative to it, so they move with it and nothing else changes, as section 9.4.3 asks. Every piece of a split inline box moves by the same offset. A percentage `top` or `bottom` against a containing block whose height depends on its contents is treated as `auto`: CSS 2 does not say, CSS Position 3 only says percentages refer to the containing block's height, and browsers treat it as `auto`, as section 10.5 does for percentage heights. The offset does not move the baseline an inline-block exports to its line. Rejected: applying the offset in a pass over the finished tree (it would need each fragment's style and containing block again).

### Layout measures through Typesetting, and tests with its fake

`StyledTextMeasurer` maps a `ComputedStyle` field for field onto a `FontRequest`, and asks Typesetting for a style's extents (`FontMetrics`) and a string's width (the one line of a one-span paragraph under `white-space: pre`). When Typesetting resolves no font, the extents are an em box with Ahem's proportions, so lines keep a height. Tests use Typesetting's `FixedWidthTextMeasurer`, whose numbers are Ahem's: ported wpt tests mostly use Ahem, so their geometry ports unchanged, and every expected file is exact arithmetic. Rejected: a fake of Layout's own (it would differ from the one every other package tests with). Until inline formatting contexts became paragraphs (the decision above), Layout also segmented text and broke lines itself, at spaces only and left to right.

### Collapsed spaces are removed, not kept at zero width

CSS Text 3 says a collapsible space after another is "collapsed to have zero advance width" and keeps its soft wrap opportunity. Layout removes it: the space before it already ends the segment, so the opportunity is the same and the text Paint gets has no invisible characters. Segment breaks that collapse become spaces in every script (section 4.1.3 leaves the rule to the browser; the East Asian removal rule is not done). Carriage returns are spaces and form feeds are not white space, as section 4.1 says, which changed `Box.isCollapsibleWhiteSpace` from the earlier reading.

### Every inline box and every run of text counts toward line height

Section 10.8.1 gives an inline box with no glyphs a strut, and boxes with glyphs the A' and D' of each glyph. Layout counts each inline box's own font's A' and D' whether it has text or not, and each text run's, which is what browsers do and what CSS Inline 3 says. With one font per box the two readings agree.

### Lines that do not exist make no fragment

A line with no text, no preserved white space, no inline box with margins, padding, or borders, no atomic inline, and no forced break at its end is dropped, empty inline boxes on it included. Section 9.4.2 says to treat it "as not existing for any other purpose", and its zero height would place nothing anyway. A block whose only content is such a line has no line boxes, so its margins can collapse through it.

### `sub` and `super` use WebKit's offsets

CSS 2 leaves "the proper position for subscripts" to the browser. Layout lowers by a fifth of the parent's font size plus one pixel and raises by a third plus one, WebKit's numbers, so a page here and in the WebKit oracle line up.

### Inline-blocks shrink to fit with simplified intrinsic widths

Width `auto` on an inline-block is shrink-to-fit (CSS 2, section 10.3.9), from min-content and max-content widths computed by `IntrinsicWidths`: for inline content, the widest line when broken at every opportunity and at none, through the same breaker; for block content, the largest child contribution. Percentages of the containing block resolve against 0, and a percentage `width`, `min-width`, or `max-width` counts as `auto` and none while computing them. Rejected for now: CSS Box Sizing 3's full contribution rules (cyclic percentage handling, `min-content` keywords), which nothing needs yet.

### A box with `height: 0` and in-flow children does not collapse through

Section 8.3.1 lists the pairs of margins that are adjoining. A box's own top and bottom margins are a pair only when it has "no in-flow children", and a last child's bottom margin adjoins its parent's only "if the parent has 'auto' computed height". So for `height: 0` with children there is no chain from the box's top margin to its bottom margin, and Layout does not collapse them. The informative note further down the section ("A box's own margins collapse if [...] it has a 'height' of either 0 or 'auto' [...] and all of its in-flow children's margins (if any) collapse") reads the other way, and so do browsers. The normative list wins here; `cases/margin-collapse/zero-height-box-with-a-child` pins the result and says what browsers do. If wpt disagrees once it can run, change `MarginAdjacency.ownMarginsAdjoin` and that fixture.

### A percentage height that is treated as `auto` collapses as `auto`

CSS 2.2 says such a height's "used height is calculated as if 'auto' was specified", which leaves its computed value a percentage, while the margin collapsing rules ask for an "'auto' computed 'height'". CSS 2.1 said the value "computes to 'auto'", and browsers collapse. Layout follows 2.1 and browsers: `BlockHeight.specified` is nil in both cases and collapsing reads only that.

### Blocks are laid out before they are placed

`BlockLayout.layout` returns a block's fragment and its collapsing margins; the parent's `BlockFlow` places it. The fragment's relative coordinates mean a placed subtree never needs touching again. Floats added a position passed down into each child as well (see "Blocks know where they are in their block formatting context"); the collapsing margins still come back up the same way, and `BlockFlow` still decides where each child goes.

### Unsupported layout modes fall back to block flow

A flex, grid, or table container is a block container that starts a block formatting context; table parts are blocks; `inline-flex` and friends are inline-blocks. Rejected: dropping such boxes (content disappears) and trapping (a page with one flex container renders nothing). Content in the wrong place is the most useful wrong answer for the milestones before those modes exist.

### White space between blocks makes no box

When a block container's inline-level children are wrapped in anonymous block boxes, a run that is nothing but collapsible white space text is dropped, and so is such a run between two blocks inside an inline. Section 9.2.2.1: "White space content that would subsequently be collapsed away according to the 'white-space' property does not generate any anonymous inline boxes." Rejected: making the boxes and letting inline layout find them empty. That works too (an empty line box is ignored), but every `\n` between two paragraphs would cost a box and a fragment. Which characters collapse depends on `white-space-collapse`; `Box.isCollapsibleWhiteSpace` holds the rule.

### The fragment tree is a tree of values with parent-relative rectangles

A fragment holds its children in an array, and its rectangle is relative to its parent's. Rejected: a flat array with indices, which is what `StyledTree` and the DOM use. The difference is that a fragment tree is written once and never mutated, never walked upward, and its nodes need no names. As a tree of values, a subtree is one array reference, so a later incremental layout can reuse an unchanged subtree by copying a pointer; relative rectangles are what make a moved subtree unchanged. It is also the shape Paint wants (one recursive walk that accumulates an offset) and the shape the compiler can write `Codable` for. Rejected: absolute rectangles (simpler for Paint by one addition, but every fragment below a moved box changes). `dump()` prints absolute positions because that is what a person compares with a browser's `getBoundingClientRect()`.

### `Fragment` is an enum of small structs

One case per kind of fragment, each with its own struct, and a three-line `Codable` that writes the case name as the single key. Rejected: one struct with a `kind` and optional fields (every text fragment would carry three empty `EdgeSizes`, and nothing would say which fields go with which kind). The compiler's enum coding was rejected only because it writes an unlabelled value as `{ "box": { "_0": { ... } } }`.

### Fragments name styled nodes and carry no style

A fragment has geometry and a `StyledNodeID`. Colors, border styles, fonts, and everything else Paint needs are read from the styled tree. Rejected: copying resolved colors and border styles into fragments. It would make Layout's output depend on properties Layout does not use, and make every fragment bigger. The cost is that Paint needs both trees, which it has.

### Geometry types come from `DisplayList`

`Point`, `Size`, and `Rectangle` are `DisplayList`'s. Paint turns fragments into display list commands, so with shared types a border box goes into a `fillRectangle` untouched. Rejected: Layout's own three types. They would be field-for-field copies, and any file importing both modules (all of Paint) would have to qualify every `Rectangle`. The dependency is on a package that depends on nothing and whose geometry types are settled. `EdgeSizes` is defined here because `DisplayList` has nothing like it. StyleOutput made the opposite choice for color, for its own reasons.

### The module has no type named `Layout`

`DisplayList` has a type with the module's name and pays for it (see its `AGENT.md`). Here the entry point is `DocumentLayout`, so `Layout.Fragment` always means the module's. In a file that also imports SwiftUI, which has a `Layout` protocol, write `Layout::Fragment`.

### The box tree is internal

Only the fragment tree is public. Box construction can then change (for instance, to an arena, or to building lazily) without anyone noticing. Tests reach it with `@testable import` and compare `Box.dump()`.
