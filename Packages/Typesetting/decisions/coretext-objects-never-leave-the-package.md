# CoreText objects never leave the package

`CTFont`, `CTLine`, and `CTRun` are internal.
The public API is plain `Sendable` values, so Layout can hold shaped text in a layout tree, compare it in tests, and pass it between tasks.
Rejected: an opaque handle wrapping a `CTLine` for Paint to draw with `CTLineDraw`: the display list is the contract with Raster, and it is glyphs, not CoreText objects.
The cost is that a `CTFont` is found again from its plain-data name on each shape; `CoreTextFontCache` keeps one per resolved font for the life of the process (emptied at 512 entries).
