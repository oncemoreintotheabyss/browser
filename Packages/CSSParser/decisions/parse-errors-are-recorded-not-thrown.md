# Parse errors are recorded, not thrown

The specification never stops at a parse error, so the tokenizer appends a `CSSParseError` (kind and offset) to `parseErrors` and carries on.
Only the places where the specification says "this is a parse error" record one; a bad-url token caused by whitespace inside the URL is not called an error by the tokenizer section, so it records none.
Rejected: a callback or delegate, which would make the tokenizer no longer plain `Sendable` data.
