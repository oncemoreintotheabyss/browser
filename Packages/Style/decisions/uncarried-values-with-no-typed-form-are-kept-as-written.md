# Uncarried values with no typed form are kept as written once they match

An uncarried property whose grammar has no specified value here yet (`offset-path`, `offset-rotate`) is matched against its grammar and its component values are kept as written, as `SpecifiedValue.matched`.
Nothing computes an uncarried property, so a typed value would have no reader; the `StyleOutput` change that gives the property a place also gives it a typed value.
Typed values are still used where one exists (`offset-distance` is a length, `offset-position` a position).
Accepting any value was rejected: an invalid declaration must be dropped, so that the cascade falls back to an earlier valid one and `@supports` answers right.
`BasicShapeGrammar` matches the basic shapes of CSS Shapes 1 for `offset-path`, the one grammar `clip-path` and `shape-outside` will use too.
It does not match `shape()`, and it takes any string as `path()`'s path data, without reading it as SVG path data.
