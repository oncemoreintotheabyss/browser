# Specified values are serialized from the components as written

`ComponentSpecifiedSerialization` writes a specified value from the declaration's component values, once `DeclarationParser` has accepted them, as `FontSpecifiedSerialization` does for the font properties.
The parsed values lose what CSSOM writes: a named color is an sRGB color, `left` in `justify-self` is `start`, `legacy` is `normal`, `safe` is dropped, and a shadow's parts lose the order they were written in.
Rejected: widening `SpecifiedValue` to keep each of these, which would touch the cascade and computing for nothing they use.
A value with a part a serializer cannot write gives nil, and the caller keeps the text as written.
`background-position` of one value writes `center` for the other axis (`left center`, `center bottom`), as browsers do, so the order of the parts is always horizontal then vertical.
