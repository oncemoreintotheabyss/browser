# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added boxes that establish a block formatting context keeping clear of floats (CSS 2, section 9.5): beside them, narrowed if their width is `auto`, or below them.

- Added `clear` and clearance (CSS 2, section 9.5.2) for blocks and floats, with the margin collapsing it interrupts, and floats at the top of a block whose margins are still collapsing waiting for them to settle, as browsers do.

- Added floats in inline content and line boxes shortened beside floats: a float goes at the top of the line it is met on if it fits there and below it if not, and a line too narrow for its content beside a float moves down. A line fragment's rectangle is now the space beside the floats, not always the whole content box. A float met in an inline formatting context is a child of the block container's fragment, after the line it was met on.

- Added floats among blocks (CSS 2, section 9.5.1): out of flow, shrink-to-fit, placed by the nine rules, and taken into the height of the box that establishes their block formatting context (section 10.6.7). A float's fragment is a child of its parent's fragment, among the other children in document order.

- Added relative positioning of blocks, inline-blocks, and inline boxes.
- Added fragment tree fixtures with text for Paint: `generated-content`, `headings-and-paragraphs`, and `mixed-inline`.
- Added inline-blocks, sized by shrink-to-fit from min-content and max-content widths, and aligned by their last line's baseline.
- Added inline layout: line boxes, white space processing, line breaking at spaces, inline boxes split across lines, `line-height` and `vertical-align`, `text-align`, measured through Typesetting's `TextMeasuring`. `DocumentLayout(viewport:textMeasurer:)` takes Typesetting's `TextMeasurer`, or `FixedWidthTextMeasurer` in tests. `Fragment` has `line` and `text` cases.
- Added `Tests/Fixtures/fragment-trees/nested-blocks`, a fragment tree fixture for Paint, as JSON and as text.
- Added margin collapsing per CSS 2 section 8.3.1: siblings, parent with first and last child, through empty boxes, and the cases that prevent it, with cases ported from web-platform-tests.
- Added block layout: widths and horizontal margins (CSS 2 sections 10.3.3 and 10.4), heights (10.5, 10.6.3, 10.7), `box-sizing`, and the viewport as initial containing block.
- Added box tree construction: `display: none` and `contents`, anonymous block boxes, and inline boxes broken around blocks.
- Added the layout tree types `FragmentTree`, `Fragment`, `BoxFragment`, `EdgeSizes`, with `FragmentTree.dump()`, and the entry point `DocumentLayout`.
- Generated the Layout package.
