# Numbers are rounded as exact decimals of their shortest digits

ToIntlMathematicalValue reads a Number through Number::toString, so `DecimalValue` holds those shortest digits exactly, and FormatNumericToString rounds them as decimal digits: `1.005` rounds to two fraction digits as `1.01`, as ECMA-402 and shipping engines do.
Rejected: rounding the `Double` itself or Foundation's `Decimal`, which round the binary value (`1.00`) or have 38 digits, too few for `1e+21` with 100 fraction digits.
Rejected: NumberFormatter for the digits, which rounds by ICU's rules and has no `lessPrecision` or `morePrecision`.
FormatNumericToString's string has no sign, as in the spec; the sign stays on `rounded`, and PartitionNumberPattern will choose the pattern by it.
