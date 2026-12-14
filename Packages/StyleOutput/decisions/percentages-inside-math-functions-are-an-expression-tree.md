# Percentages inside math functions are an expression tree

`LengthPercentage.expression(CalculationExpression)` carries what `pixels + percent` cannot: a percentage inside `min()`, `max()`, `clamp()`, `round()`, `mod()`, `rem()`, `hypot()`, `abs()`, or `sign()`, or a product of such parts.
Every relative unit is already pixels, and every part without a percentage is already a number or a length; only the functions that need nothing but arithmetic are cases, so evaluating needs no Foundation (`CalculationArithmetic` repeats Style's rules for them).
Its value is censored as a top-level calculation: NaN is 0 and an infinity is 33,554,428 pixels.
Rejected: Style's `CalculationNode` itself (this package may not depend on Style, and its trigonometric functions need Foundation); resolving such values in Style against a guessed reference (wrong for every percentage that layout resolves).
