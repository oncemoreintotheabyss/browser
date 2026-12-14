# Background layers are lists, and image URLs remember their stylesheet

`background-image`, `-position`, `-size`, `-repeat`, `-origin`, and `-clip` parse to `SpecifiedValue.backgroundLayers`, one `BackgroundLayerValue` per comma-separated layer, and compute to `StyleOutput`'s lists, layer for layer; the `background` shorthand now sets all of them, not only the color.
A position computes to a length-percentage from the near edge (`right 10px` is `calc(100% - 10px)`), so Paint never sees keywords.
A `url()` keeps the text as written; a stylesheet read with a URL (`Stylesheet.load(parsing:origin:url:loader:)`, linked and imported) marks its images relative to that URL (`relativeImages(to:)`) right after parsing, so the cascade carries the base with the value and nothing per declaration has to remember where it came from.
Images in `style` elements and attributes keep a nil base: the document's.
Rejected: resolving to absolute URLs here (Style knows no document URL and has no URL parser).
Gradients (`GradientGrammar`, CSS Images 3 and 4: linear, radial, conic, and their repeating forms) parse to a `SpecifiedGradient` and compute to `StyleOutput.ImageGradient`: lengths to pixels, percentages kept, positions as offsets from the near edges, a stop with two positions as two stops, `to left` and the other single sides as angles; interpolation hints are dropped and interpolation color spaces (`in oklab`) do not match.
Not yet: `image()`, `image-set()`, and `cross-fade()` match and draw nothing (`none`); `background-attachment` is matched by the shorthand and dropped; a `url()` that reaches a property through `var()` resolves against the document.
