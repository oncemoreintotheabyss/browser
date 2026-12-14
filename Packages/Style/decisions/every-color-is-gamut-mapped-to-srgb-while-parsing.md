# Every color is gamut mapped to sRGB while parsing

`StyleOutput.AbsoluteColor` and the display list are sRGB, so `lab()`, `lch()`, `oklab()`, `oklch()`, `color()` with every predefined space (`srgb`, `srgb-linear`, `display-p3`, `display-p3-linear`, `a98-rgb`, `prophoto-rgb`, `rec2020`, `xyz`, `xyz-d50`, `xyz-d65`), relative colors (`lab(from red l a b)`), `color-mix()`, and `light-dark()` are parsed into a `ColorValue` (a space, three components that may be missing, and alpha), then converted to sRGB with CSS Color 4's sample conversion code (section 19: the matrices, transfer functions, and Bradford adaptation, as published) and mapped into the sRGB gamut with section 14.2's binary search with local MINDE (chroma reduced in OkLCh, deltaEOK, a JND of 0.02).
That is what a browser shows on an sRGB display; the spec's computed value keeps the color's own space, which only matters for serialization, interpolation of computed values (transitions), and a wide-gamut display, none of which exist here.
Colors inside sRGB are unchanged, and `hsl()` and `hwb()` convert to sRGB directly so they stay exact.
Rejected: clipping each channel to [0, 1], which shifts hue and lightness; carrying the color's space in `AbsoluteColor`, which is a contract change for a display that cannot show it.
When `StyleOutput` gets a color space, `ColorValue` is the value to hand over.

`color-mix()` follows CSS Color 5, section 3, with CSS Values 5's "normalize mix percentages" (section 6.1, forced): one or more colors, interpolated pairwise in the given space (Oklab when none is given) as CSS Color 4, section 13, says: missing components carried forward to their analogous components, then taken from the other color, hues fixed up by `shorter`, `longer`, `increasing`, or `decreasing`, and components premultiplied by alpha.
Relative colors convert the origin the same way, so a missing origin component stays `none`.
A math function's percentage in `color-mix()` is clamped to [0%, 100%]; a literal one outside it is invalid.

`light-dark()` is the color for the element's used color scheme (see the color scheme decision).
