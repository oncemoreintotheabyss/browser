# JSON.parse reads code units straight into heap values

`JSON.parse` and `JSON.rawJSON` read text with Infra's JSON text parser, the repo's one JSON parser, through `JSONHeapBuilder`, which makes heap values with no `InfraValue` between (#1820).
The runtime is lent to the builder while the text is parsed and taken back after, since the builder protocol's methods cannot take it `inout`.
The builder runs no user code, so it needs no roots until the reviver runs; nesting past 2,000 levels is a SyntaxError, so the reviver's recursion stays shallow, and the reviver and `stringify` count their recursion toward `maximumNestedRuns`.
With a reviver, the builder also makes a JSON Parse Record per value (`JSONParseRecord`, with a primitive's source text), whose values and keys stay rooted while the reviver runs; without one it makes none.
`JSON.stringify` quotes strings with Infra's `quotedJSONString()`.
Rejected: keeping JSInterpreter's own parser and QuoteJSONString, a second implementation of each.
