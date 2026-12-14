# A flex container is sized as a block; its items are blocks laid out at given sizes

The flex container itself goes through `BlockLayout` like any block box (its width by section 10.3.3, its height from its contents), and only `layoutContents` branches to `FlexLayout`, so floats, margins, positioning, and shrink-to-fit around it need nothing new.
Each item is a block that establishes its own formatting context (`Box.isFlexItem`), laid out by `BlockLayout.layout` at the content width (and, for a column or a stretched row item, the content height) the algorithm gives it, then moved into place; its height at a width is how its cross size (row) or content size (column) is measured.
Items are laid out once at their flexed main size and again only when stretched.
Sizes are content-box throughout, outer sizes adding padding, border, and margins with `auto` as 0.
`start`, `end`, `left`, and `right` follow the writing direction against a reversed flex direction or `wrap-reverse`.
Rejected: a second, flex-only way of laying out an item's contents, and measuring items through `IntrinsicWidths` alone (a column item's height needs real layout).
Known limits, each an issue: last-baseline alignment and the container's own baselines, absolutely positioned children of the container, intrinsic sizes in the simple form of section 9.9.1 only.
