# `numericLiteralValue` validates the whole literal and reports the legacy forms

It takes the literal's full source text and returns `nil` unless that text is exactly one NumericLiteral for a Number, so the lexer needs no second copy of the separator and leading-zero rules; `isLegacy` tells it when strict mode must reject the literal.
Rejected: trusting the lexer and only computing a value, because the two would then have to agree on a grammar with several easy-to-miss corners (`08.5` is a literal, `07.5` and `0_8` are not).
BigInt literals return `nil`: the lexer already has their digits and radix, and `bigIntLiteralValue` takes those.
