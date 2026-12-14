# A clip on one axis reaches a million pixels on the other

`overflow-x: clip` with `overflow-y: visible` clips only horizontally, and the display list has only rectangular clips.
The clip rectangle is the padding box widened by 1,000,000 CSS pixels each way on the unclipped axis, far past the largest surface Raster draws (16,384 device pixels).
Rejected: infinite values, which CoreGraphics does not promise to handle in a clip.
