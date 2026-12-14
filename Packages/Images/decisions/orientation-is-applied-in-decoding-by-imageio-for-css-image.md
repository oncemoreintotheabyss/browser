# Orientation is applied in decoding, by ImageIO, for CSS `image-orientation`

`decode(_:mimeType:orientation:)` takes `CSSImageOrientation`.
With `fromImage`, the initial value, the image comes out turned, so a display list's `source` rectangle is in the pixels the page sees, and Raster needs no orientation support.
The turning is ImageIO's: a "thumbnail" with `kCGImageSourceCreateThumbnailWithTransform` as large as the image.
Rejected: writing the eight affine transforms by hand (the mirrored ones are easy to get wrong in CoreGraphics' upward `y`); carrying the orientation to Raster as a transform (every consumer would have to apply it).
CSS ignores `none` for images that are not same-origin; this package knows no origins, so that choice is the caller's.
