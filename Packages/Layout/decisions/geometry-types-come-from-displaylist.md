# Geometry types come from `DisplayList`

`Point`, `Size`, and `Rectangle` are `DisplayList`'s.
Paint turns fragments into display list commands, so with shared types a border box goes into a `fillRectangle` untouched.
Rejected: Layout's own three types.
They would be field-for-field copies, and any file importing both modules (all of Paint) would have to qualify every `Rectangle`.
The dependency is on a package that depends on nothing and whose geometry types are settled.
`EdgeSizes` is defined here because `DisplayList` has nothing like it.
StyleOutput made the opposite choice for color, for its own reasons.
