# Commands outside the surface are skipped, here rather than by each caller

Before drawing a command, the painter compares a rectangle that holds everything the command may paint with `boundingBoxOfClipPath`, which is what the surface and the open clips leave, in the current coordinates, so any transform is accounted for.
That rectangle is asked of CoreGraphics once per scope and kept until the next push or pop.
Bounds: the rectangle of a fill, the outline of a border, the destination of an image; a glyph run's glyph origins widened by three ems above and two ems below and to each side, since a glyph's ink is not known without its outline and only a command wholly outside may be skipped.
CoreGraphics does not do this itself: a glyph run outside the surface still costs its full price.

Measured with SwiftEngine's `BandDrawingBenchmark` (a 137 KB article, 2,642 commands, 41 bands of 900 by 1024 CSS pixels at 2x, release build, each band's best of five, including making the `CGImage`): drawing the whole list moved up for each band took 7.1 to 8.0 ms a band without culling and 3.1 ms with it; an empty list takes 1.8 ms (the surface and the two copies of its pixels).
Rejected: culling in the caller, by cutting each band's list to the commands that meet the band.
It measured 2.9 ms, 0.2 ms better, but needs its own copy of every command's bounds, cannot see through transforms without redoing the painter's work, and helps only that caller.
The first version asked CoreGraphics for the clip's box for every command and built arrays for each glyph run's bounds; that cost 1.2 ms a band, which keeping the box per scope and one pass over the glyphs removed.
