# Infra's JSON serializer takes Number::toString from its caller

Chosen: `serializeToJSONString(numberToString:)` and `serializeToJSONBytes(numberToString:)` take the function that writes a finite number, which callers pass as JSNumerics' `numberToString`.
`JSON.stringify` writes a number with ECMAScript's Number::toString, which JSNumerics implements, and Infra depends on no package.
Infra writes `null` for NaN and the infinities itself, as `JSON.stringify` does before it reaches Number::toString.
Infra's tests depend on JSNumerics, so that their fixtures hold what the spec gives.
Rejected: Infra depending on JSNumerics, which breaks the leaf rule decided in #1737.
Rejected: laying out `Double.description`'s digits in Infra, which would be a second Number::toString.
Rejected: `String(describing:)` for numbers, which writes `1.0` and `1e-07` where JSON gives `1` and `1e-7`.
