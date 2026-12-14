# `device-cmyk()` is converted naively, and custom color spaces never exist

No ICC profile is loaded, so `@color-profile` is still dropped with the other at-rules, and CSS Color 5's fallbacks apply: `device-cmyk()` computes to sRGB by the naive conversion of section 6.1, and `color(--name ...)` names "a non-existent color space", an invalid color, so a declaration holding one is dropped at parse time and an earlier fallback declaration stays, as in browsers without the feature.
Both still parse into a `ProfiledColor` (a profile name, any number of components clamped to [0, 1], alpha), which `ColorSerialization` writes as `color(device-cmyk ...)` and `color(--name ...)`.
Rejected: carrying a custom color into the computed style as transparent or black (nothing could show it, and a fallback declaration is what authors write).
`light-dark()` in `color_functions_5.json` is not followed: the file expects one of the two colors serialized, the first in modern form even for `white`, where CSS keeps `light-dark()` in a declared value.
