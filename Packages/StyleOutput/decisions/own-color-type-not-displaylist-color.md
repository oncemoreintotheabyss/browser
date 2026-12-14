# Own color type, not `DisplayList.Color`

`AbsoluteColor` has the same four fields as the display list's color, so Paint converts field for field.
Rejected: depending on `DisplayList` for one struct.
Style would then depend on the drawing contract, and computed colors need a wrapper anyway (`StyleColor`, for `currentcolor`).
There is no color space field yet; when wide gamut arrives it is added with sRGB as the absent-key default.
