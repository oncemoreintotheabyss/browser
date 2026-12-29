# Uncarried flow-relative properties cascade apart from their physical ones

A flow-relative uncarried property (`overscroll-behavior-inline`, `scroll-padding-block-start`) is an uncarried longhand of its own, cascaded apart from the physical one it maps to (`overscroll-behavior-x`, `scroll-padding-top`).
CSS Logical Properties 1, section 4, puts the two in one logical property group that cascades together, so a later `overscroll-behavior-x` should override an earlier `overscroll-behavior-inline` under a horizontal writing mode.
Nothing reads an uncarried value, so cascading them apart changes nothing anyone sees yet.
The `StyleOutput` change that gives the physical properties a place makes the flow-relative ones `PropertyID.logical`, mapped as `margin-inline-start` is.
Rejected: a `LogicalProperty` case per uncarried group now, which would need a physical `StyleProperty` to map to, and so the contract change first.
