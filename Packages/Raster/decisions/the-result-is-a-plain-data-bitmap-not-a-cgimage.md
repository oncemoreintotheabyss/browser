# The result is a plain-data `Bitmap`, not a `CGImage`

`render` returns bytes in a fixed layout.
Tests read pixels directly, the value is `Sendable` and `Hashable` without ceremony, and nothing about it says CoreGraphics.
The cost is one copy of the pixels per render.
`makeImage()` converts when a `CGImage` is wanted.
