# Where CSS leaves an initial value to the browser

`color` starts as opaque black (`CanvasText` in a light color scheme) and `font-family` as the generic `serif`, which is what browsers do.
Border widths start at 0 because the initial style is `none` (the computed value of `medium` under `none`).
