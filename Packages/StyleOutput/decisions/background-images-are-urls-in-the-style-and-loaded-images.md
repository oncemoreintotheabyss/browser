# Background images are URLs in the style and loaded images on the tree

A `background-image` is an `ImageReference`: the URL as written and the URL of the stylesheet it came from, unresolved, since Style does not know the document's URL and resolving belongs with loading.
Whoever builds the tree loads each reference and records it with `StyledTree.setImage(_:for:)` as a `ReplacedContent` (the image's number and natural size, the same facts an `<img>` carries), and Paint looks backgrounds up there.
Rejected: resolving URLs in Style (it would need the document's base URL and a URL parser, for no gain to Layout or Paint); image numbers in the computed style (styles are shared between elements and computed before anything loads).
The layer properties are lists as the cascade gives them, not padded to the number of images: CSS repeats or drops values at used-value time, which is Paint's.
`background-attachment` is not here yet.
