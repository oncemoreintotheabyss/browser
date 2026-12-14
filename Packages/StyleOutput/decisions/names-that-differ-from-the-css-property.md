# Names that differ from the CSS property

`FloatSide` for the value of `float` (the member is still `style.float`), because a type named `Float` would shadow Swift's.
`LineStyle` for border styles, which is CSS's own name for the value type (`<line-style>`) and does not clash with the display list's `BorderStyle`.
