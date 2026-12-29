# font-size: math scales by 0.71 per step of math-depth

MathML Core's scale factor for `font-size: math` uses the inherited font's OpenType MATH table (`scriptPercentScaleDown` and `scriptScriptPercentScaleDown`) for the first two steps of depth when the font has one, and 0.71 per step otherwise.
Style does not read fonts' tables, so it always takes the 0.71 path: the parent's size times 0.71 to the power of the change in depth, inverted when the depth goes down.
Rejected: a font metrics seam for the two MATH constants now, since nothing lays out math yet and the 0.71 path is what the specification gives for a font without the table.
`math-depth` is computed before `font-size`, since `font-size: math` reads the element's own computed depth.
An `add()` past `Int`'s range is held at its limit rather than trapping.
