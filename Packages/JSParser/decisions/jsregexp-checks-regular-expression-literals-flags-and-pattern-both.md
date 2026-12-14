# JSRegExp checks regular expression literals, flags and pattern both

IsValidRegularExpressionLiteral is `JSRegExpFlags(source:)` and `JSRegExpPattern(source:flags:)` on the literal's text; the error becomes a `JSSyntaxError` at the literal.
The tree keeps the text (`regularExpressionLiteral(pattern:flags:)`), and the pattern is parsed again when the literal is evaluated.
Rejected: keeping the parser's own flag check (the same rules in two places); storing JSRegExp's tree in the syntax tree (the flat tree's payloads are plain bytes, and the runtime needs the text anyway for `source`).
Until JSRegExp existed the parser checked flags itself.
