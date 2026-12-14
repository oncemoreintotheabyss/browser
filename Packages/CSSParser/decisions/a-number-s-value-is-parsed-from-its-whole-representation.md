# A number's value is parsed from its whole representation by `Double.init(_: String)`

The specification multiplies the number part by ten to the power of the exponent part, which is exact only in real arithmetic.
Parsing the text in one step gives the correctly rounded `Double`, the same value JavaScript engines give.
A number too large for a `Double` is infinite and one too small is zero; clamping is left to whoever uses the value.
Rejected: doing the multiplication in floating point, which is off by a unit in the last place for some inputs.
