# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added `Tests/Fixtures/fragment-trees/nested-blocks`, a fragment tree fixture for Paint, as JSON and as text.
- Added margin collapsing per CSS 2 section 8.3.1: siblings, parent with first and last child, through empty boxes, and the cases that prevent it, with cases ported from web-platform-tests.
- Added block layout: widths and horizontal margins (CSS 2 sections 10.3.3 and 10.4), heights (10.5, 10.6.3, 10.7), `box-sizing`, and the viewport as initial containing block.
- Added box tree construction: `display: none` and `contents`, anonymous block boxes, and inline boxes broken around blocks.
- Added the layout tree types `FragmentTree`, `Fragment`, `BoxFragment`, `EdgeSizes`, with `FragmentTree.dump()`, and the entry point `DocumentLayout`.
- Generated the Layout package.
