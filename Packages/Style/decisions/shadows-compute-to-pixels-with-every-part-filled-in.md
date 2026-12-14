# Shadows compute to pixels with every part filled in

`box-shadow` and `text-shadow` parse to `SpecifiedValue.shadows` and compute to `StyleOutput.Shadow` lists with lengths in pixels, a missing blur or spread as 0, and a missing color as `currentcolor` (resolved by Paint, against the element whose shadow it is; `text-shadow` inherits, and CSS Text Decoration resolves its `currentcolor` against the element whose text casts it).
