# The display list is drawn in bands of 1024 CSS pixels, each the list moved up by a transform, in a `LazyVStack` (first each a `DisplayListView`; now each a kept picture, above)

Measured: a band of `welcome.html` at 900 by 1024 and 2x draws in 15 ms in a debug build, 5 ms in release.
One `DisplayListView` of the whole page was rejected: Raster refuses surfaces over 16,384 device pixels, which a page passes at 8,192 CSS pixels at 2x, and it draws the whole page whenever its body runs.
`PageCanvas` is `Equatable` on a counter of renderings, so moving the pointer (which changes the hovered link) does not draw the page again.
