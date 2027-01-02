# Layout

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

Turns a styled tree into a layout tree: builds the box tree, sizes and places every box for a viewport, and hands back positioned fragments as plain data.

Not here: the cascade (Style), painting order and display lists (Paint), fonts and shaping (the text package; Layout measures text through a protocol), scrolling, hit testing, and incremental relayout.
Layout is a pure function of the styled tree and the viewport.

## Contract

Consumed: `StyledTree` and `ComputedStyle` from `StyleOutput` (read its `AGENT.md` for what Style guarantees); `Point`, `Size`, `Rectangle` from `DisplayList`; and from `Typesetting`, the `TextMeasuring` protocol (`lines(of:availableWidth:)` and `metrics(of:)`) with `Paragraph`, `TextSpan`, `InlineBox`, `AtomicInline`, `ParagraphStyle` and its `WhiteSpace`, `WordBreak`, and `OverflowWrap`, the lines (`TextLine`, `LineRun`, `ShapedRun`, `LineAtomicInline`, `InlineBoxFragment`), `FontRequest`, and `FontMetrics`.

Exposed to other packages, all `Sendable`, `Hashable`, `Codable` values except `DocumentLayout` and the measuring protocol:

- `DocumentLayout`: `DocumentLayout(viewport:textMeasurer:isQuirksMode:).fragmentTree(for:)` lays out a `StyledTree`; `isQuirksMode` (default `false`) is true for a document in quirks mode, not limited-quirks.
  Fragments are in used lengths, so scaled by `zoom`: compare them with the styles of `styledTree.zoomed()`, not of the tree Style built.
- `FragmentTree`: `viewport` and `root`.
  `dump()` gives a deterministic text form.
- `Fragment`: one node of the layout tree, an enum: `.box(BoxFragment)`, `.line(LineFragment)`, `.text(TextFragment)`.
  `rectangle`, `node`, and `children` read the fields every case has.
- `BoxFragment`: `kind` (`block`, `inline`, `atomicInline`), `node`, `borderBox`, `margin`, `border`, `padding`, `children`, and the derived `paddingBox` and `contentBox`.
  `isHiddenEmptyCell` is true for a cell that `empty-cells: hide` hides, which draws no background or border, its rows' and columns' included.
- `LineFragment`: one line box.
  `rectangle` (the space the floats leave beside the line inside the block container's content box: the whole content box width when there are none), `baseline` (down from the line's top), `children`.
  `truncation` is what `text-overflow` does to it, or nil: the `left` and `right` edges of the visible part, each nil when nothing is hidden on that side, and the `marks` (ellipses or strings) to draw beside it.
  The children are where they would be without it, so hit testing and selection ignore it.
  `ellipsis` is the one at the end of the last line that shows in a line-clamp container, drawn after the children, or nil; it is not in any text node.
- `isSuppressed` on a `BoxFragment` or a `LineFragment`: it comes after the clamp point of a line-clamp container, so neither it nor anything in it shows.
  Only the outermost one says so: walk `shownChildren` instead of `children` for what is painted, hit, or scrolled to.
- `TextFragment`: a run of one text node's text on one line.
  `node` (the text node), `rectangle` (advance width by ascent plus descent), `baseline` (down from the rectangle's top), `text`, `bidiLevel`, `sourceOffsets` (for each UTF-16 offset into `text`, its end included, the offset into the text node's text it stands for), and `caretPositions` (for each such offset, where the caret goes, from the rectangle's left edge).
  For hit testing and selection: `isRightToLeft`, `sourceRange`, `sourceOffset(nearestTo:)`, and `horizontalExtent(ofSource:)`.
- `EdgeSizes`: top, right, bottom, left.

What Paint can rely on:

- Every length is CSS pixels, origin top-left, `y` down, as in `DisplayList`.
- A fragment's rectangle is relative to the top-left corner of its parent fragment's rectangle.
  The root's is relative to the viewport with nothing scrolled.
  Add up the origins on the way down to get absolute positions.
  (`dump()` prints absolute positions.)
- `BoxFragment.node` names the node of the `StyledTree` that was laid out.
  Read colors, border styles, `overflow`, `opacity`, `z-index`, `position`, and `visibility` from `styledTree.style(of: node)`.
  A nil `node` is an anonymous box: it paints nothing itself.
- Border widths and padding on the fragment are used values.
  Paint draws a border side with the fragment's width and the style's color and line style.
  A side with width 0 draws nothing.
- Children are in box tree order, which is document order.
  Paint, not Layout, sorts them into painting order (CSS 2, appendix E); `kind` and the node's style hold what that needs.
- `margin` is for inspection only.
  An inline box's top and bottom margins are always 0 there: they have no effect on layout.
- Fragments may overflow their parent (a child taller than a fixed-height parent, a negative margin, a word wider than its line, a hanging space).
  Layout does not clip.
- A block container's children are either all boxes (block-level) or all lines, plus its floats, absolutely positioned boxes, and outside marker.
  A line holds text, inline box pieces, and atomic inlines (`kind: atomicInline`, laid out inside like a block).
  An inline box's fragment holds text, inline box pieces, and atomic inlines.
- An absolutely positioned box (`position: absolute` or `fixed`) is a `kind: block` fragment that is a child of its containing block's fragment: the nearest ancestor with `position` other than `static` (the piece of an inline box the box was met in, when that ancestor is an inline box) or with layout containment, the nearest ancestor with layout containment for a fixed box, or the root's fragment when there is none.
  Its rectangle is relative to that parent like any other, so for a fixed box it is relative to the root's border box; nothing scrolls, so that is where it stays.
  It goes among that parent's children in place of where it would have been, or right after the child it would have been inside, so a block container's children may be lines and boxes together.
  It may overlap anything and stick out of its parent; it takes no room and moves nothing.
  Clip it only by its parent and the parent's ancestors.
- A list item's outside marker (its `::marker` node when `list-style-position` is `outside`) is a `kind: block` fragment for the marker's node, the first child of the item's fragment, with a line inside holding its text.
  It sits before the start edge of the item's first line box (after its right edge in a right-to-left item), on that line's baseline, or at the top of the item's content box when there is no line.
  It takes no room and may stick out of the item.
  Paint it as inline content, as the line it holds already says.
  An `inside` marker is an ordinary inline box, the item's first.
- A float is a `kind: block` fragment whose node's style has `float` other than `none`.
  It is a child of the fragment of the block container it is in (its containing block): among the block-level children in document order, or, in an inline formatting context, right after the line it was met on (a float inside an inline box is not a child of the inline box's fragment).
  Floats may overlap block-level siblings and stick out of their parent; lines never overlap them.
- An inline box broken across lines or around a block has one fragment per piece, each with the same `node`.
  Its left border and padding are on the first piece only, its right ones on the last; a piece's `border` and `padding` say which sides it has.
  Paint draws each piece's background over its border box and its borders from `border`.
- An inline box's border box is its content area (the font's ascent plus descent, around the baseline of its text) plus vertical padding and border, as CSS 2 section 10.6.1 has it; it may stick out of its line box.
- Draw a text fragment by shaping `text` in the font of `styledTree.style(of: node)` and placing the run's origin at the fragment's left edge, `baseline` below its top.
  Collapsed white space is gone from `text`; a preserved tab is a fragment of its own whose `text` is `"\t"` and draws nothing.
  Hanging spaces at the end of a line are in `text` and in the width.
  Fragments on a line are in visual order, left to right; a run of right-to-left text is a fragment of its own, and its `text` is in logical order, so shape it right to left (the bidirectional algorithm on the fragment's own text gives that).

## JSON

The compiler's `Codable`, as in `DisplayList`: a struct is an object keyed by property name and every key is required.
`Fragment` is an object with one key naming its case: `{ "box": { ... } }`, `{ "line": { ... } }`, `{ "text": { ... } }`.
`StyledNodeID` is a bare number: the node's position in document order in the styled tree, from 0.
`node` is absent for an anonymous box.

## What is laid out

- Box tree: block-level and inline-level boxes from `display`; `display: none` and `display: contents`; anonymous block boxes around inline content that has block siblings; inline boxes broken around blocks inside them; no boxes for white space that would collapse away between blocks.
- Block layout: the viewport as initial containing block; width and horizontal margins (`auto`, percentages, over-constrained, both directions); `box-sizing`; `min-width` and `max-width`; `height`, `min-height`, `max-height` including percentages against definite and indefinite heights; height from content; margin collapsing.
- Inline layout: inline formatting contexts in line boxes, each a Typesetting paragraph; white space processing phases I and II for every `white-space-collapse` value, with `text-wrap-mode`; `text-transform` between the two phases, except `math-auto` and the case mappings of single languages; line breaking by Typesetting: the Unicode line breaking algorithm with CSS's tailorings, breaks around atomic inlines, `word-break` and `overflow-wrap` per inline box, dictionary breaks in Thai, Lao, Khmer, and Myanmar, greedy filling, and shaping and kerning across whole runs; bidirectional reordering; preserved tabs at tab stops of 8 spaces; hanging and conditionally hanging spaces; inline boxes split across lines; `line-height` with the strut, half-leading, and every `vertical-align` value; `text-align` (`justify` as `start`); lines that do not exist (section 9.4.2); inline-blocks with shrink-to-fit widths from min-content and max-content widths, aligned by their last line's baseline.
- `text-overflow` (CSS Overflow 4, section 4.1) with `clip`, `ellipsis`, and strings, at one edge or both, whole characters and atomic inlines at a time; `fade` is not done ([#4218](https://github.com/oncemoreintotheabyss/browser/issues/4218)).
- `-webkit-line-clamp` (CSS Overflow 4, sections 4.2, 5.2, and 5.3.1): lines counted through the blocks of the clamped box's block formatting context, cut after the last that shows, which ends in an ellipsis.
- Not yet in inline layout: `unicode-bidi` (inline boxes are transparent to the bidirectional algorithm), `::first-line`, East Asian segment break removal.
- Replaced elements (CSS 2, sections 10.3.2, 10.3.4, 10.3.6, 10.6.2, and 10.4's table): a styled node with `replacedContent` makes a box with no children, an atomic inline or, when its outer display type is `block` or it floats, a block-level box.
  Its content box comes from `width` and `height` and the natural width, height, and ratio (or the one `aspect-ratio` prefers), held within the minimum and maximum sizes (keeping the ratio when both are `auto`); a block-level one gets its margins from the block equation, so `auto` margins center it; an inline one sits with its bottom margin edge on the baseline; a block-level one keeps off floats.
  An image that has not loaded is 0 by 0 unless sized.
- Size containment (CSS Containment 2, section 3.2, and `inline-size` from Containment 3): a box with `contain: size` or `strict` has an `auto` height of 0 and the intrinsic widths of an empty box, `inline-size` only the widths, and a contained image has no natural size; internal table boxes other than captions are not affected.
  Layout containment (section 3.3; `layout`, `content`, `strict`): the box establishes a block formatting context, is the containing block for absolutely and fixed positioned descendants, and as an inline-block sits on its line by its bottom margin edge; non-atomic inline boxes and internal table boxes other than cells and captions are not affected.
  Paint containment is Paint's.
- Fieldsets (HTML, section 15.3.13): a fieldset and its rendered legend (its first `legend` child that neither floats nor is absolutely positioned, blockified) establish formatting contexts; the legend shrinks to fit the fieldset's content width, is placed across by its margins, and sits over the top border, centered on it when the border is the taller; the contents start below the larger of the border and the legend's margin box, and the legend's spill past the border comes off a fixed `height`; the legend counts in the fieldset's intrinsic widths.
  Not yet: `justify-self` on the legend (issue 1285).
- Relative positioning (CSS 2, section 9.4.3) of blocks, inline-blocks, inline boxes, and floats: the fragment moves after layout, nothing else does.
- List markers (CSS Lists 3, sections 3.1 and 3.5): `inside` markers are the item's first inline box, as Style places them; `outside` markers are out of flow, shrink to fit their text, and sit before the start edge of the item's first line box (found through in-flow blocks at any depth), on its baseline.
- Floats (CSS 2, section 9.5): out of flow and blockified; shrink-to-fit widths (10.3.5); placed by the nine rules of 9.5.1 among blocks and in lines; line boxes shortened beside them, and moved down when what is on them does not fit; `clear` and clearance (9.5.2) on blocks and floats; boxes that establish a block formatting context (`overflow` other than `visible`, `flow-root` and the other non-flow `display` values, layout containment, floats, inline-blocks, the root) keep their floats in and their border boxes off the floats outside, narrowing beside them or moving below; `auto` heights of those boxes take in their floats (10.6.7).
- Absolute and fixed positioning (CSS 2, sections 9.6, 10.1, 10.3.7, and 10.6.4): out of flow and blockified; containing blocks (a positioned or layout-contained block's padding box, the bounding box of a positioned inline box's first and last pieces, the initial containing block, the viewport for `fixed`); static positions in block flow, on lines, and in flex containers (CSS Flexible Box Layout 1, section 4.1: where `justify-content` and `align-self` would put a sole item in the content box); the width and height equations with `auto` insets, sizes, and margins, shrink-to-fit widths, heights from content including floats, `min-*` and `max-*` sizes, and over-constrained boxes in both directions.
- Not yet: sticky positioning (`sticky` is laid out as `static`, though it is a containing block), replaced elements positioned absolutely (sized as replaced, but placed by the equations for non-replaced boxes, so one placed by `right` or `bottom` alone is off); in grid layout, baseline alignment, `justify-content` and `align-content` other than stretching `auto` tracks, absolutely positioned children, and `subgrid`; in table layout, `border-collapse`, captions outside the table's box, and an anonymous table around misparented rows and cells; in flex layout, a flex container's own baselines (it exports a block's), and `visibility: collapse`; `min-content`, `max-content`, and `fit-content` on heights (they behave as `auto` on the block axis, as CSS Box Sizing 3 allows), image markers (`list-style-image`), writing modes other than `horizontal-tb` (only a flex container's axes follow its writing mode, and an `auto` width, its block size, comes from its lines; its height, block layout, and text are laid out as horizontal), fragmentation.

## How the code is arranged

- `Sources/Layout/BoxTree/`: `Box`, `BoxTreeBuilder`, and `AnonymousBoxes` (the two fix-ups that leave every block container with only block-level or only inline-level children).
- `Sources/Layout/Block/`: one file per rule set.
  `BlockWidth` (CSS 2 sections 10.3.3 and 10.4), `BlockHeight` (10.5 and 10.7), `CollapsingMargin` (the arithmetic of 8.3.1), `MarginAdjacency` (which margins are adjoining), `FlowPosition` (where a block is in its block formatting context), `BlockFlow` (stacking children and collapsing as it goes), `BlockLayout` (ties them together; 10.6.3, 10.6.7) and `BlockContentsLayout` (a container's children: blocks and floats one under the other, or lines).
  `RenderedLegend` places a fieldset's legend over its top border.
- `Sources/Layout/Float/`: `FloatContext` (the floats of one block formatting context and the space they leave), `FloatPlacement` (the nine rules of 9.5.1), `FloatQueue` (floats waiting for margins to settle), `LaidOutFloat` (a sized float and its fragment), `ProvisionalFloats` (moving fragments of floats placed after their container was done), `InlineFloats` (floats met while filling lines), `Clearance` (9.5.2), `FloatAvoidance` (boxes that establish a block formatting context beside floats).
- `Sources/Layout/Block/IntrinsicWidths.swift`: min-content and max-content widths (CSS Box Sizing 3, section 5), for shrink-to-fit.
- `Sources/Layout/Inline/`: one inline formatting context goes through, in order, `InlineContentBuilder` (flattens the box tree into an `InlineContent`: a Typesetting `Paragraph` of spans and inline boxes, what each came from, and where floats and absolutely positioned boxes are in the text; it runs `WhiteSpaceCollapsing`, phase I, removes collapsible spaces at the start, and applies `text-transform` with `TextTransforming`), `LineSource` and `ParagraphSlice` (Typesetting's lines, one at a time, each at its own width), `LineLeaves`, `LineTree`, and `LinePlacement` (a `TextLine` into `PlacedItem`s: text, tabs, hanging spaces, atomic inlines, and static positions, nested in inline box pieces), `VerticalAlignment` and `LineBoxBuilder` (section 10.8, `text-align`), and `FragmentPlacement` (fragments).
  `InlineLayout` runs them and meets floats on the line they are on.
  `StyledTextMeasurer` measures single strings and font extents.
- `Sources/Layout/Positioned/`: absolute and fixed positioning.
  `StaticPosition` (the placeholders normal flow leaves), `AbsolutePositioning` (the pass after normal flow that finds them and puts each box in its containing block), `PlaceholderSearch` and `FragmentPath` (finding and changing fragments in a finished tree), `AbsoluteBoxLayout` (one box's size and place) and `AbsoluteAxis` (the equations of 10.3.7 and 10.6.4, one axis at a time, placing an `auto` pair of insets by `StaticAlignment`).
  `Flex/FlexStaticPosition` aligns a flex container's absolutely positioned child in its content box.
- `Sources/Layout/Flex/`: flex layout (CSS Flexible Box Layout 1, section 9), reached from `BlockLayout.layoutContents` when the box is a flex container.
  `FlexLayout` runs the steps: `prepared` items (`FlexItem`, with `ItemWidths` and `ItemHeights` for flex base sizes and automatic minimums), `FlexLines`, `FlexibleLengths`, `lineCrossSizes` (`FlexLayout+Cross`, stretching), and `FlexPlacement` with `ContentPlacement` for `justify-content` and `align-content`.
  `FlexAxes` maps main and cross onto the physical axes.
  `AnonymousBoxes.wrappingFlexItems` makes the items in the box tree; `IntrinsicWidths+Flex` gives a flex container's intrinsic widths, from a row item's contributions in `IntrinsicWidths+FlexItem`.
- `Sources/Layout/Grid/`: grid layout (CSS Grid Layout 2, sections 8 to 12), reached from `BlockLayout.layoutContents` when the box is a grid container.
  `ExplicitGridAxis` is the explicit grid on one axis (the template's tracks, `grid-template-areas`, every line's names with the areas' `-start` and `-end`, and the `auto-fit` tracks that collapse when empty); `GridPlacement` (with `Span`, which resolves numbered and named lines and spans against it, and `Occupancy`) places items, explicitly and by auto-placement; `GridTrackSizing` sizes one axis's tracks into a `GridTracks`, which places areas along them with the gaps; `GridLayout` sizes columns from items' intrinsic contributions, lays each item out at its area's width (`GridItemLayout`), sizes rows from their heights, then stretches or aligns each item; `IntrinsicWidths+Grid` gives a grid container's intrinsic widths; `AnonymousBoxes.wrappingGridItems` makes the items.
- `Sources/Layout/Table/`: table layout (CSS 2, chapter 17), reached from `BlockLayout.layoutContents` when the box is a table; its width comes from `BlockWidth.resolvedTable`.
  `AnonymousBoxes.fixingTable` adds the anonymous rows and cells, and `wrappingTableParts` the anonymous tables around parts outside one; `TableGrid` sorts rows (header group first, footer group last); each cell in the slots `TableSlots` finds for it, with columns that no cell starts or ends at and no `TableColumnBox` (a `col` or `colgroup`) gives a width merged away; `TableMeasure` is what one cell or `col` asks for, `TableColumn` what a column ends up asking for, `TableColumns` works those out and gives the table's intrinsic widths, and `TableColumnSharing` shares a width out among columns, the table's or a spanning cell's; `FixedTableColumns` takes the place of both for `table-layout: fixed`; `TableTracks` is the sized columns or rows with their `border-spacing`; `TableCaptions` puts the captions around the bordered box (`BoxFragment.tableGrid`); `CollapsedBorders` resolves the borders of a `border-collapse: collapse` table into its cells' widths, and gives the pieces for Paint to draw (`BoxFragment.collapsedBorders`); `TableLayout` and `TableRows` lay out row groups, rows, and cells.
- `Sources/Layout/Fragments/`: the output types and `dump()`.
- Every algorithm carries a comment citing the section it implements and quoting the sentences it follows.
  Keep that up: when the code and the quote disagree, one of them is a bug.

### How margin collapsing is computed

Each block is laid out by itself and reports three things to its parent: the set of margins adjoining its top margin (its own, plus its first child's when nothing separates them, and so on down), the same for its bottom margin, and whether margins collapse through it.
`BlockFlow` then walks the children in order, keeping the set of margins gathered since the last child that margins did not collapse through.
A set is two numbers, the largest positive margin and the largest negative one, because that is all section 8.3.1's arithmetic needs.

With floats, a block's contents depend on where it is (a line beside a float is shorter), so each block is also told where it is before it is laid out: see the decision "Blocks know where they are in their block formatting context".

## Conformance

"Done" is defined by web-platform-tests, `css/CSS2/` and the `css/css-*` folders for the newer modules.
They are reference tests: a page and a second page that must render the same.
Running them needs parsing, Style, Paint, and Raster, so they cannot run yet and there is no ratchet yet.
When the whole pipeline exists, the ratchet (expected failures per upstream file) belongs in whichever package runs it.

One part already runs: **web-platform-tests `css/css-flexbox` pages that check their own layout** with `check-layout-th.js` (235 of them at the pinned commit, subfolders included).
`FlexboxConformanceTests` runs them with `CheckLayoutRatchet`, which takes a folder (searched as the wpt manifest does, so `support` files are left out) and a row name, for any other folder of such pages.
`CheckLayoutPage` parses each with DocumentParser, styles it with Style (its `style` elements and the stylesheets it links to, read from the checkout by `SuiteStylesheetLoader`), lays it out at 800 by 600 with `FixedWidthTextMeasurer`, and checks every element's `data-expected-width`, `-height`, `-client-width`, `-client-height`, `-bounding-client-rect-width` and `-height`, `data-offset-x`, and `data-offset-y` as the script does (`PlacedBoxes`: `offsetLeft` and `offsetTop` from the offset parent's padding edge, or the document's origin under `body`), rounded to whole pixels.
It parses and styles with scripting enabled, one value for both, since the pages are written for a browser that scripts: `noscript` is hidden and `canvas` replaced.
A page passes when every check holds; any other `data-expected-*` attribute fails it.
A page that needs scripting is skipped as needing scripting, which counts as one test not run: one with no checks in its markup, or whose scripts or event handler attributes do more than call `checkLayout` (`CheckLayoutScripts`).
The ratchet is ConformanceRunner's (`CheckLayoutRatchet` is its adapter): the pages expected to fail are listed in `Tests/ExpectedFailures/wpt/css/css-flexbox.txt`, by their paths in the folder; `CONFORMANCE_RATCHET=tighten script/test` drops the ones that pass, `CONFORMANCE_VERBOSE=1` prints each failure's mismatches, and a page whose run throws is an error rather than stopping the run.
Each `img` takes the natural size of the file its `src` names in the checkout (`CheckLayoutImages`, decoded with Images); a `data:` URL, an `object`, and SVG are not loaded.
Most failures are vertical writing modes and baseline alignment.
Results go to the conformance report as "wpt css-flexbox" under CSS.
The folder's `parsing` files check property values, not layout: Style runs them and reports them under the same row name, and this package leaves them out.
Subtests are counted from scripts read only from the folders `script/bootstrap` fetches (`CheckLayoutRatchet.fetchedFolders`); a file whose helper lies outside them counts as a lower bound.
The ratchet and its adapter are in the `LayoutConformanceTests` target, apart from the unit tests in `LayoutTests`, so that `swift test --filter LayoutTests` builds and runs no ratchet.
ConformanceRunner, DocumentParser, DOM, Images, JSLexer, Style, and WPTSubtests are dependencies of `LayoutConformanceTests` only.

**web-platform-tests `css/css-align`, `css/css-box`, `css/css-grid`, `css/css-inline`, `css/css-overflow`, `css/css-sizing`, and `css/css-tables` check-layout pages run the same way**, each under a test struct named for its module (`AlignConformanceTests`, `BoxConformanceTests`, `GridConformanceTests`, `InlineConformanceTests`, `OverflowConformanceTests`, `SizingConformanceTests`, `TablesConformanceTests`), with expected failures in `Tests/ExpectedFailures/wpt/css/<directory>.txt`, reported as "wpt" and the directory's name, with its spec's current level.
Each ratchet counts the rest of its directory in the same record (`countsTheRest`): every other test file's cases, by WPTSubtests' `WPTDirectoryCases`, skipped as not run yet.
Reftests are among them, since RenderPage does not run these directories yet; when it does, they leave this count in the same change.
Left out (`foldersLeftOut`): `parsing`, which Style reports in its row of the same name, except in `css/css-tables`, whose `parsing` Style does not run, and `stretch/parsing.html` of `css/css-sizing`, which Style reports too.

**The box, flow, and fragmentation modules' directories, and those of paged media, anchor positioning, shapes, exclusions, ruby, and rhythm, with `css/printing`, are counted as not run yet** (`WPTModulesNotRunYetTests`, #906, #907), one row per module named after its directory ("wpt css-display") with its spec's current level, each one record by WPTSubtests' `WPTDirectoryCases`: every reftest one skipped case, every testharness.js file its subtests.
`script/bootstrap` fetches those directories whole.
Left out: the `parsing` folders of `css/css-content`, `css/css-display`, `css/css-lists`, `css/css-logical`, `css/css-page`, `css/css-position`, `css/css-viewport/zoom`, and `css/css-writing-modes`, which Style runs and reports in its rows of the same names, `css/css-contain` (Style's row), the directories a check-layout ratchet counts whole (above), and `css/css-zoom`, whose only test is a crash test that WPTSubtests does not count yet (#2935).
When RenderPage's reftest ratchet starts running one of these directories, the files it runs leave this count in the same change.

For everything else, until then:

- `script/bootstrap` fetches nine folders of `css/CSS2`, four of `css/css-text`, and `css/css-lists` at a pinned commit to `Suites/wpt`, for reading.
- There is no ratchet: nothing runs wpt, so there is no pass count to hold.
- Cases are ported by hand into `Tests/Fixtures/cases/`: a styled tree as JSON (what the test's markup and style sheet compute to) and the fragment tree it must lay out to, as the text `FragmentTree.dump()` writes.
  Each case's `source` names the wpt commit and file, or the section of the specification it is an example of, or `own`.
- The expected geometry is exact.
  Everything here is arithmetic on the inputs, because every test measures text with Typesetting's fake, `FixedWidthTextMeasurer`: every character, space included, one em wide, ascent 0.8 em, descent 0.2 em, no line gap, x-height 0.8 em.
  Those are the numbers of Ahem, the font most wpt layout tests use, so a test written for Ahem ports with its own numbers.

## Fixtures

- `Tests/Fixtures/cases/<area>/<name>.json` and `.txt`: one case each, as above.
  The `.json` holds `description`, `source`, `viewport`, and `tree` (a `StyledTree`).
- `Tests/Fixtures/box-trees/<name>.json` and `.txt`: the same, but the text is the box tree (`Box.dump()`), for the rules that decide which boxes exist.
- `Tests/Fixtures/style-output-box-trees/<name>.txt`: the box trees of the StyleOutput package's fixtures.
- `Tests/Fixtures/fragment-trees/<name>.json` and `.txt`: for Paint.
  The fragment tree of `../StyleOutput/Tests/Fixtures/<name>.json` laid out in a viewport 800 wide and 600 tall, as JSON and as text, with text measured by `FixedWidthTextMeasurer`.
  So far: `generated-content`, `headings-and-paragraphs`, `mixed-inline`, `nested-blocks`.
  Text widths in them are Ahem's, not any real font's: Paint should draw them with whatever font it resolves and expect glyphs not to fill the boxes exactly.

Expected files are written by hand where the arithmetic is short (every case in `cases/` so far was).
`RECORD_FIXTURES=1 script/test` writes what Layout produces over what was expected; read the diff before committing it, since a recorded file only proves that Layout does what it did.

Changing a fixture in StyleOutput changes files here: do both in one PR.

## Next

In the order the milestones need them:

1. `unicode-bidi`, which Typesetting takes already, once Style computes it.
   (`letter-spacing`, `word-spacing`, `tab-size`, and `line-break` go to Typesetting through `TextSpacing`; a preserved tab's fragment takes its width from `tab-size` too.)
2. Justification.
3. Sticky positioning, once there is scrolling.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
