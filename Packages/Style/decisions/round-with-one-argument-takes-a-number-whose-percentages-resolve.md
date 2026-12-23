# round() with one argument takes a number whose percentages resolve to a length

CSS Values 4, section 10.3, lets `round()` leave out its step when the value's type "matches `<number>`".
In a width, `100% / 100px` has no exponent left but a percent hint of length, which the Typed OM's matching rejects.
We take it anyway (`CalculationType.isNumberOnceResolved`), as web-platform-tests' `css/css-values/calc-percentage-in-number-functions.html` expects: its percentages are resolved against the containing block even inside a function that returns a number.
Rejected: keeping the strict match, which drops `calc(100% / round(100% / 100px))` as invalid.
`pow()`, `sqrt()`, `log()`, and `exp()` still use the strict match, since `StyleOutput.CalculationExpression` cannot carry them to layout yet (#2477).
