# Numeric literals are converted here

, to `Double` or to BigInt digits, so the parser needs no number parsing.
Legacy forms are accepted and labelled in `notation`.
Rejected: rejecting legacy octal in the lexer (it does not know strict mode, and a function body's `"use strict"` applies backwards to its parameters).
