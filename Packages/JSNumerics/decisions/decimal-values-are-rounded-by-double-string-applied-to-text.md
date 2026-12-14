# Decimal values are rounded by `Double(String)`, applied to text rebuilt from the recognized digits

It was measured to be correctly rounded (see above), which is the best RoundMVResult permits.
Rejected: passing the input through after validating it, because the two grammars differ in ways that are easy to miss (a NUL ends Swift's parse).
Rejected: writing Eisel-Lemire or a big-decimal fallback, since the standard library already has one.
The cost is one small allocation per conversion; a fast path for short integers can come later if a profile asks for it.
