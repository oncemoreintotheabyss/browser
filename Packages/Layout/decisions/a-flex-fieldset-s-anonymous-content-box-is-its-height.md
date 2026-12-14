# A flex fieldset's anonymous content box is its `height` without the limits, not a box

(issue 1176): `Box.isFieldset` (from `StyledTree.elementName(of:)`) makes `FlexLayout` take `BlockHeight.withoutLimits`, so a column flexes and breaks against `height` alone while the fieldset itself still honors `min-height` and `max-height`.
Grid layout reads no `min-height` or `max-height` yet, so a grid fieldset needs nothing.
Rejected: an anonymous box in the box tree, which every fragment consumer (Paint, offsets) would then have to see through.
