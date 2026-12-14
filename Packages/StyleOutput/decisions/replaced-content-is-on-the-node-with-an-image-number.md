# Replaced content is on the node, with an image number and natural size

A replaced element (an `<img>` today) carries a `ReplacedContent`: the number of the image to draw and its natural width and height, all optional because an image that has not loaded, or failed, is still a replaced element (HTML sizes it from its attributes).
Whoever builds the tree has decoded the image already and chooses the number, as it chooses `StyledNodeOrigin.node`; Paint passes it on as `DisplayList.ImageIdentifier(rawValue:)`, and the one who rasters is given the image under it.
So Layout and Paint read everything from the tree, and fixtures stay plain data.
It is a field on the node, not a property of `ComputedStyle`: the cascade does not produce it, and `object-fit` and the like, which it does produce, belong in the style.
`setReplacedContent(_:of:)` exists apart from `appendElement` so a builder can mark an element after the fact, and so the many callers of `appendElement` do not change.

The image's size in its own pixels is there too, when it differs from the natural size: HTML divides an image's pixels by its density (EXIF resolution now, `srcset` later) to get its natural size, while a display list's `drawImage` source rectangle is in pixels, and Paint has no other way to know them.

A form control's lack of a natural aspect ratio is a flag, `hasNaturalAspectRatio`, true unless said otherwise, and `naturalAspectRatio` honors it, so Layout needs no change to read it (issue 1223).
Rejected: an optional stored ratio beside the natural size (every image would have to set it, and it could disagree with the size); a kind of content (`image`, `canvas`, `formControl`), which says more than Layout needs.

Rejected: the image's URL in the tree with a protocol Layout and Paint ask for sizes and identifiers (the way text is measured).
Images, unlike text, are not measured by layout but known before it, and a protocol would make every fragment tree depend on a second input that fixtures could not show.
Rejected: `DisplayList.ImageIdentifier` itself in the tree, which would give this package its first dependency.
Rejected: a natural aspect ratio stored apart from the dimensions; a raster image has both dimensions, and SVG's ratio-only case can add a field when SVG comes.
