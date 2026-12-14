# A replaced flex item is laid out with its flexed sizes written into its `width` and `height`

(issues 1222 and 1237, `FlexLayout.replaced`), so `ReplacedSize` keeps them and transfers the size it was not given through the ratio.
Rejected: letting `layoutReplaced` take its width from `given` for every caller, since boxes beside floats, absolutely positioned boxes, and grid items hand in widths from the non-replaced equations, which would be wrong for an image.
