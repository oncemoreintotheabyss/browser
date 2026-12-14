# Own geometry types, not `CGPoint` and `CGRect`

`Point`, `Size`, `Rectangle`, and `AffineTransform` are defined here.
Rejected: CoreFoundation's `CGPoint`/`CGSize`/`CGRect`, although they are on every Apple platform and would save Raster a conversion.
Reasons: their `Codable` form is nested unlabelled arrays, which is poor to write by hand; their fields are `CGFloat`, a second floating-point type in every producer; they bring `import CoreGraphics` (or Foundation) into a package whose point is to depend on nothing; and there is no `CGRect`-like rounded rectangle, so the package would mix its own types with borrowed ones anyway.
The conversion in Raster is a few lines.

`Point`'s fields are `x` and `y`, with SwiftLint's `identifier_name` length rule switched off for that one file: they are the names every reader expects.
`AffineTransform`'s fields are spelled out (`scaleX`, `shearY`, ...) since `a`, `b`, `c`, `d` reveal nothing; its documentation maps them to CSS `matrix()` and `CGAffineTransform`.
