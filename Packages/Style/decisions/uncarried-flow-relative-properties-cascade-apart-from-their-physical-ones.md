# Uncarried flow-relative properties cascade apart from their physical ones

A flow-relative uncarried property (`scroll-padding-block-start`) is an uncarried longhand of its own, cascaded apart from the physical one it maps to (`scroll-padding-top`).
CSS Logical Properties 1, section 4, puts the two in one logical property group that cascades together, so a later `scroll-padding-top` should override an earlier `scroll-padding-block-start` under a horizontal writing mode.
Nothing reads an uncarried value, so cascading them apart changes nothing anyone sees yet.
The `StyleOutput` change that gives the physical properties a place makes the flow-relative ones `PropertyID.logical`, mapped as `margin-inline-start` is; `overscroll-behavior-block` and `overscroll-behavior-inline` already are.
Rejected: a `LogicalProperty` case per uncarried group now, which would need a physical `StyleProperty` to map to, and so the contract change first.
