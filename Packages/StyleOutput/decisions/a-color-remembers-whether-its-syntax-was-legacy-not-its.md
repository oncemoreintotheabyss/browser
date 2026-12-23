# A color remembers whether its syntax was legacy, not its color space

`AbsoluteColor.isLegacy` says whether `getComputedStyle()` writes the color as `rgb()` or as `color(srgb …)`: CSS Color 4 and 5 serialize a named, hex, `rgb()`, `hsl()`, or `hwb()` color as `rgb()`, and a `color(srgb …)`, a relative color, or a `color-mix()` in an sRGB space as `color(srgb …)` (#2483).
It is true when absent from JSON, so every existing fixture and producer stays as it was.
Rejected: a color space field.
Every color is still gamut mapped to sRGB while parsing, so a space other than sRGB would name components the color no longer has; that field waits for wide-gamut colors, as `own-color-type-not-displaylist-color.md` says.
Rejected: keeping the flag in Style only.
The computed value is what crosses into `StyleOutput`, and inheritance copies it, so an inherited `color(srgb …)` must still serialize as one.
Two colors that differ only in the flag are not equal; painting reads the components and ignores it.
