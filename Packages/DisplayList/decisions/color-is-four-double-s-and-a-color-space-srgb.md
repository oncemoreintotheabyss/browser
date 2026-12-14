# Color is four `Double`s and a color space; sRGB is the only space today

`Color` holds red, green, blue, and alpha, not premultiplied, and a `ColorSpace` that has one case, `srgb`.
CSS colors are sRGB unless written with `color()`, so this covers everything the first milestones can express.
Wide gamut arrives as new `ColorSpace` cases (`displayP3` first) with no change to `Color`'s shape; components are `Double` and not clamped by this package, so out-of-range values for extended spaces are representable.
The type is named `Color` with a `colorSpace` property so that no name has to begin with the initialism sRGB (`STYLE.md`); the case is `srgb`.
Rejected: 8-bit components (cannot hold wide gamut or CSS's fractional alpha exactly); a color space on the whole list (CSS allows mixing per color); `Float` (half the size, but then every consumer converts, and a command is already under its size budget).
