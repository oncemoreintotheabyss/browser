# Shorthands set every longhand; the ones a value leaves out are `initial`

Every shorthand's definition says omitted longhands are reset to their initial values, and the CSS-wide keyword `initial` says exactly that, so a shorthand parses to one `DeclaredValue` per longhand, using `.cssWide(.initial)` for the omitted ones.
No property needs its initial value spelled out a second time as a specified value.
