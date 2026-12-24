# Math functions are typed calculation trees, linear parts folded into `SpecifiedLength`

Every math function of CSS Values 4, section 10 (`calc()`, `min()`, `max()`, `clamp()`, `round()`, `mod()`, `rem()`, the trigonometric and exponential functions, `abs()`, `sign()`, and the constants) parses into a `CalculationNode` tree typed with CSS Typed OM 1's type algebra (`CalculationType`: exponents per base type and a percent hint, "add two types", "multiply two types", "invert a type", "make a type consistent"), so `calc(1px * 2px / 1px)` is a length and `calc(.25 + 25%)` in `opacity` is invalid, as section 10.9 says.
Percentages take the type of what they resolve against in the context (`<length>` in `margin-left`, themselves in `opacity`).
A tree of a length type then becomes a `SpecifiedLength`: sums and products by numbers fold into its terms and percentage; any other part is evaluated now when it holds only absolute units, and otherwise kept in `SpecifiedLength.calculations` and evaluated with the element's font and viewport when computed.
Angles are carried in degrees and the trigonometric functions get explicit factors of π/180, so the evaluator is plain arithmetic.
NaN, infinities, and signed zeros follow section 10.9.2 inside a tree and are censored at the top: NaN and 0⁻ become 0, and an infinite length is clamped to 33,554,428 pixels (Chromium's largest layout unit; the spec leaves the limit to the UA), an infinite `<integer>` to the range of `Int32`.

A percentage inside a part that is not linear, such as `width: min(50%, 20px)` or `round(10%, 1px)`, can only be resolved at layout: the part is kept in `SpecifiedLength.calculations`, and when computed, `LengthContext.expression(of:)` turns the value into a `StyleOutput.LengthPercentage.expression` (every relative unit resolved, every part without a percentage evaluated), which Layout resolves with `resolved(against:)` wherever it resolves percentages.
`font-size`, `line-height`, and `vertical-align`, whose percentages are resolved when computed, resolve the same expression against their own basis.
A `<length>` that allows no percentage refuses one anywhere in a math function.

Not supported, each making its declaration invalid:

- A percentage under a function the expression cannot carry: the trigonometric and exponential functions, `sqrt()`, `pow()`, `log()`, and `atan2()` (`CalculationNode.canCarryPercentages`).
  They need Foundation, which `StyleOutput` does not use, and no real stylesheet puts a percentage there.
- `round(line-width, ...)`, which needs the device pixel ratio while parsing.

A written `-0` inside a math function is read as 0⁻, as browsers read it (#2519).
Section 10.9.2 says "''0'', ''+0'' and ''-0'' all produce the standard "unsigned" zero", but Chrome 162, Firefox 164, and Safari Technology Preview 259 each pass all 162 subtests of web-platform-tests' `css/css-values/signed-zero.html` (wpt.fyi, WPT 87cad1c4fe), which expect 0⁻.
Rejected: the spec's unsigned zero, which no shipping engine follows; a CSSWG issue on the text is drafted on #2519.
Rejected: keeping only `calc()` and adding `min()` and `max()` by hand, which repeats the type checking for each function.
