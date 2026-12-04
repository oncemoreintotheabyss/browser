# Layout

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

Turns a styled tree into a layout tree: builds the box tree, sizes and places every box for a viewport, and hands back positioned fragments as plain data.

Not here: the cascade (Style), painting order and display lists (Paint), fonts and shaping (the text package; Layout measures text through a protocol), scrolling, hit testing, and incremental relayout. Layout is a pure function of the styled tree and the viewport.

## Contract

Consumed: `StyledTree` and `ComputedStyle` from `StyleOutput` (read its `AGENT.md` for what Style guarantees); `Point`, `Size`, `Rectangle` from `DisplayList`; and from `Typesetting`, the `TextMeasuring` protocol (`lines(of:availableWidth:)` and `metrics(of:)`) with `Paragraph`, `ParagraphStyle`, `FontRequest`, and `FontMetrics`.

Exposed to other packages, all `Sendable`, `Hashable`, `Codable` values except `DocumentLayout` and the measuring protocol:

- `DocumentLayout`: `DocumentLayout(viewport:textMeasurer:).fragmentTree(for:)` lays out a `StyledTree`.
- `FragmentTree`: `viewport` and `root`. `dump()` gives a deterministic text form.
- `Fragment`: one node of the layout tree, an enum: `.box(BoxFragment)`, `.line(LineFragment)`, `.text(TextFragment)`. `rectangle`, `node`, and `children` read the fields every case has.
- `BoxFragment`: `kind` (`block`, `inline`, `atomicInline`), `node`, `borderBox`, `margin`, `border`, `padding`, `children`, and the derived `paddingBox` and `contentBox`.
- `LineFragment`: one line box. `rectangle` (as wide as the block container's content box), `baseline` (down from the line's top), `children`.
- `TextFragment`: a run of one text node's text on one line. `node` (the text node), `rectangle` (advance width by ascent plus descent), `baseline` (down from the rectangle's top), `text`.
- `EdgeSizes`: top, right, bottom, left.

What Paint can rely on:

- Every length is CSS pixels, origin top-left, `y` down, as in `DisplayList`.
- A fragment's rectangle is relative to the top-left corner of its parent fragment's rectangle. The root's is relative to the viewport with nothing scrolled. Add up the origins on the way down to get absolute positions. (`dump()` prints absolute positions.)
- `BoxFragment.node` names the node of the `StyledTree` that was laid out. Read colors, border styles, `overflow`, `opacity`, `z-index`, `position`, and `visibility` from `styledTree.style(of: node)`. A nil `node` is an anonymous box: it paints nothing itself.
- Border widths and padding on the fragment are used values. Paint draws a border side with the fragment's width and the style's color and line style. A side with width 0 draws nothing.
- Children are in box tree order, which is document order. Paint, not Layout, sorts them into painting order (CSS 2, appendix E); `kind` and the node's style hold what that needs.
- `margin` is for inspection only. An inline box's top and bottom margins are always 0 there: they have no effect on layout.
- Fragments may overflow their parent (a child taller than a fixed-height parent, a negative margin, a word wider than its line, a hanging space). Layout does not clip.
- A block container's children are either all boxes (block-level) or all lines. A line holds text, inline box pieces, and atomic inlines (`kind: atomicInline`, laid out inside like a block). An inline box's fragment holds text, inline box pieces, and atomic inlines.
- An inline box broken across lines or around a block has one fragment per piece, each with the same `node`. Its left border and padding are on the first piece only, its right ones on the last; a piece's `border` and `padding` say which sides it has. Paint draws each piece's background over its border box and its borders from `border`.
- An inline box's border box is its content area (the font's ascent plus descent, around the baseline of its text) plus vertical padding and border, as CSS 2 section 10.6.1 has it; it may stick out of its line box.
- Draw a text fragment by shaping `text` in the font of `styledTree.style(of: node)` and placing the run's origin at the fragment's left edge, `baseline` below its top. Collapsed white space is gone from `text`; a preserved tab is a fragment of its own whose `text` is `"\t"` and draws nothing. Hanging spaces at the end of a line are in `text` and in the width.

## JSON

The compiler's `Codable`, as in `DisplayList`: a struct is an object keyed by property name and every key is required. `Fragment` is an object with one key naming its case: `{ "box": { ... } }`, `{ "line": { ... } }`, `{ "text": { ... } }`. `StyledNodeID` is a bare number: the node's position in document order in the styled tree, from 0. `node` is absent for an anonymous box.

## What is laid out

- Box tree: block-level and inline-level boxes from `display`; `display: none` and `display: contents`; anonymous block boxes around inline content that has block siblings; inline boxes broken around blocks inside them; no boxes for white space that would collapse away between blocks.
- Block layout: the viewport as initial containing block; width and horizontal margins (`auto`, percentages, over-constrained, both directions); `box-sizing`; `min-width` and `max-width`; `height`, `min-height`, `max-height` including percentages against definite and indefinite heights; height from content; margin collapsing.
- Inline layout: inline formatting contexts in line boxes; white space processing phases I and II for every `white-space-collapse` value, with `text-wrap-mode`; soft wrap opportunities after spaces and U+200B only; greedy line breaking; preserved tabs at tab stops of 8 spaces; hanging and conditionally hanging spaces; inline boxes split across lines; `line-height` with the strut, half-leading, and every `vertical-align` value; `text-align` (`justify` as `start`); lines that do not exist (section 9.4.2); inline-blocks with shrink-to-fit widths from min-content and max-content widths, aligned by their last line's baseline.
- Not yet in inline layout: the Unicode line breaking algorithm (breaks after punctuation, in scripts without spaces), `word-break` and `overflow-wrap`, justification, bidirectional reordering (everything is laid out left to right; `direction` only picks the side for `start` and `end`), `text-indent`, `letter-spacing`, `word-spacing`, `tab-size` (not in the computed style yet), `::first-line`, East Asian segment break removal, replaced elements, kerning or shaping across the edges of text segments.
- Relative positioning (CSS 2, section 9.4.3) of blocks, inline-blocks, and inline boxes: the fragment moves after layout, nothing else does.
- Not yet: floats and `clear` (a float is laid out as if `float: none`), absolute, fixed, and sticky positioning (`absolute` and `fixed` boxes stay in flow; `sticky` is `static`), flex, grid, and table layout (their containers are laid out as block containers that start a block formatting context, table parts as blocks), `min-content`, `max-content`, and `fit-content` sizes (treated as `auto`), list markers outside the principal box, writing modes other than `horizontal-tb`, fragmentation.

## How the code is arranged

- `Sources/Layout/BoxTree/`: `Box`, `BoxTreeBuilder`, and `AnonymousBoxes` (the two fix-ups that leave every block container with only block-level or only inline-level children).
- `Sources/Layout/Block/`: one file per rule set. `BlockWidth` (CSS 2 sections 10.3.3 and 10.4), `BlockHeight` (10.5 and 10.7), `CollapsingMargin` (the arithmetic of 8.3.1), `MarginAdjacency` (which margins are adjoining), `BlockFlow` (stacking children and collapsing as it goes), `BlockLayout` (ties them together; 10.6.3).
- `Sources/Layout/Block/IntrinsicWidths.swift`: min-content and max-content widths (CSS Box Sizing 3, section 5), for shrink-to-fit.
- `Sources/Layout/Inline/`: one inline formatting context goes through, in order, `InlineContentBuilder` (flattens the box tree into `InlineItem`s, running `WhiteSpaceCollapsing`, phase I, and `TextSegmenter`, which cuts text at soft wrap opportunities), `LineBreaker` (items into lines), `LineTrimming` (phase II), `HorizontalPlacement` (x positions, inline box pieces), `VerticalAlignment` and `LineBoxBuilder` (section 10.8, `text-align`), and `FragmentPlacement` (fragments). `InlineLayout` runs them. `StyledTextMeasurer` is the one place that talks to Typesetting.
- `Sources/Layout/Fragments/`: the output types and `dump()`.
- Every algorithm carries a comment citing the section it implements and quoting the sentences it follows. Keep that up: when the code and the quote disagree, one of them is a bug.

### How margin collapsing is computed

Each block is laid out by itself and reports three things to its parent: the set of margins adjoining its top margin (its own, plus its first child's when nothing separates them, and so on down), the same for its bottom margin, and whether margins collapse through it. `BlockFlow` then walks the children in order, keeping the set of margins gathered since the last child that margins did not collapse through. A set is two numbers, the largest positive margin and the largest negative one, because that is all section 8.3.1's arithmetic needs.

A child's layout does not depend on where it ends up, so nothing is laid out twice. That stops being true with floats (a line box is shortened by a float beside it, so a block's contents depend on its position): see "Next" below.

## Conformance

"Done" is defined by web-platform-tests, `css/CSS2/` and the `css/css-*` folders for the newer modules. They are reference tests: a page and a second page that must render the same. Running them needs parsing, Style, Paint, and Raster, so they cannot run yet and there is no ratchet yet. When the whole pipeline exists, the ratchet (expected failures per upstream file) belongs in whichever package runs it.

Until then:

- `script/bootstrap` fetches five folders of `css/CSS2` at a pinned commit to `Suites/wpt`, for reading.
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

1. Hand whole inline formatting contexts to Typesetting's paragraph layout (see "Layout measures words through Typesetting"): UAX #14 breaks, bidi, `overflow-wrap`, `word-break`, and shaping across segment edges. Needs Typesetting to reserve widths for inline box edges and atomic inlines and to take white space per span: a Typesetting task first.
2. Floats and `clear`. Blocks must then know their position in the block formatting context while they are laid out. The usual way: lay a block out at the position its margins would give it if nothing more collapsed, and lay it out again if that turns out wrong. Line boxes then get shorter beside a float, so `LineBreaker` needs a width per line.
3. Absolute and fixed positioning (CSS 2, sections 10.3.7 and 10.6.4): out of flow, laid out against the padding box of the nearest positioned ancestor once that is sized.
4. Bidirectional reordering, `overflow-wrap`, `word-break`, and justification, most of which come with Typesetting's line breaking.

## Decisions

Newest first. What was chosen, what was rejected, and why.

### Relative positioning moves the fragment, and percentages of an `auto` height are `auto`

A relatively positioned box is laid out as if it were not, and its fragment's origin moves by the offset when its parent places it (`LaidOutBlock.relativeOffset`, `InlineBoxInfo.relativeOffset`). Its children are relative to it, so they move with it and nothing else changes, as section 9.4.3 asks. Every piece of a split inline box moves by the same offset. A percentage `top` or `bottom` against a containing block whose height depends on its contents is treated as `auto`: CSS 2 does not say, CSS Position 3 only says percentages refer to the containing block's height, and browsers treat it as `auto`, as section 10.5 does for percentage heights. The offset does not move the baseline an inline-block exports to its line. Rejected: applying the offset in a pass over the finished tree (it would need each fragment's style and containing block again).

### Layout measures words through Typesetting

Inline layout was first written on a provisional protocol of Layout's own (`width(of:in:)` and `extents(of:)`), because Typesetting's `TextMeasuring` was still in review; it landed (PR 174) before this work merged, and Layout moved onto it in the same PR. Typesetting's protocol is paragraph-level: `lines(of: Paragraph, availableWidth:)` and `metrics(of: FontRequest)`, with one `ParagraphStyle` per paragraph and no room for inline box margins, borders, and padding or atomic inlines. So Layout keeps its own segmenting and line breaking and uses Typesetting narrowly, in `StyledTextMeasurer` (internal): the width of a segment is the one line of a one-span paragraph under `white-space: pre`; a style's extents are `FontMetrics`; a `ComputedStyle` maps field for field onto a `FontRequest`. When Typesetting resolves no font, the extents are an em box with Ahem's proportions, so lines keep a height.

Tests use Typesetting's `FixedWidthTextMeasurer`, whose numbers are Ahem's. Ported wpt tests mostly use Ahem, so their geometry ports unchanged, and every expected file is exact arithmetic.

What this costs: Layout breaks only at spaces, lays out left to right, and loses kerning and shaping across segment edges, all of which Typesetting's paragraph layout already does. The way forward is for Typesetting's paragraphs to grow what Layout needs (per-span white space, widths reserved for inline box edges and atomic inlines) and for Layout to hand it each inline formatting context; that needs a change in Typesetting, which is another task. Rejected: building on Typesetting's paragraph layout now and dropping inline box edges from line fitting (padded spans would overflow their lines); a fake of Layout's own (it would differ from the one every other package tests with).

### Layout segments and breaks lines itself

White space processing, soft wrap opportunities, and greedy line breaking are in Layout (`Inline/`), working through `InlineItem`s that include the starts and ends of inline boxes and atomic inlines, because whether a group fits depends on margins, borders, and padding that only Layout knows. Text between two soft wrap opportunities is one segment, measured whole; widths of segments are added, so kerning across a segment edge is lost. Opportunities are after spaces and U+200B only. Rejected: a full UAX #14 here (Typesetting has one), and measuring a whole line at once (a line's width must be known before it is chosen).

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

`BlockLayout.layout` returns a block's fragment and its collapsing margins; the parent's `BlockFlow` places it. Rejected for now: passing the block formatting context's state (current position, pending margin) down into each child, as engines with floats do. It is needed for floats and nothing else, costs relayout when a guess is wrong, and would have made margin collapsing harder to check against the specification. The fragment's relative coordinates mean a placed subtree never needs touching again.

### Unsupported layout modes fall back to block flow

A flex, grid, or table container is a block container that starts a block formatting context; table parts are blocks; `inline-flex` and friends are inline-blocks; floats and absolutely positioned boxes stay in normal flow. Rejected: dropping such boxes (content disappears) and trapping (a page with one flex container renders nothing). Content in the wrong place is the most useful wrong answer for the milestones before those modes exist.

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
