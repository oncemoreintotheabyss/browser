# Font specified values are serialized from the components as written

`FontSpecifiedSerialization` writes `font` and the font longhands from the declaration's component values, once `DeclarationParser` has accepted them, not from their `SpecifiedValue`.
The parsed values lose what CSSOM writes: `bold` is a weight of 700, `condensed` a width of 75%, a math function its result, `oblique` an angle of 14 degrees, and generic families `StyleOutput` has no case for are dropped.
Rejected: widening `SpecifiedValue` and `StyleOutput.FontStyle` to keep each of these, which would touch the cascade and computing for nothing they use.
The `font` shorthand's parts come from `FontShorthandParts`, the one parser of its grammar, which keeps the components of each part.
A math function in `font-weight`, `font-width`, or an `oblique` angle may be out of the grammar's range and is clamped while parsing, as CSS Values 4, section 10.12, says; a literal out of range is invalid.
