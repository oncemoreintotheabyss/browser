# Images: crop on whole pixels, default interpolation

When `source` is on whole image pixels, the image is cropped first, so that scaling samples nothing outside the source (no bleeding from a neighboring sprite).
A fractional `source` draws the whole image under a clip, which can bleed by a fraction of a pixel at the edges.
Interpolation is CoreGraphics' default until `image-rendering` exists in the display list.
Rejected: forcing nearest-neighbor, which is exact but wrong for photographs.
