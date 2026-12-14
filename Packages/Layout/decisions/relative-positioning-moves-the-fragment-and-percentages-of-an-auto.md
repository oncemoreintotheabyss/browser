# Relative positioning moves the fragment, and percentages of an `auto` height are `auto`

A relatively positioned box is laid out as if it were not, and its fragment's origin moves by the offset when its parent places it (`LaidOutBlock.relativeOffset`, `InlineBoxInfo.relativeOffset`).
Its children are relative to it, so they move with it and nothing else changes, as section 9.4.3 asks.
Every piece of a split inline box moves by the same offset.
A percentage `top` or `bottom` against a containing block whose height depends on its contents is treated as `auto`: CSS 2 does not say, CSS Position 3 only says percentages refer to the containing block's height, and browsers treat it as `auto`, as section 10.5 does for percentage heights.
The offset does not move the baseline an inline-block exports to its line.
Rejected: applying the offset in a pass over the finished tree (it would need each fragment's style and containing block again).
