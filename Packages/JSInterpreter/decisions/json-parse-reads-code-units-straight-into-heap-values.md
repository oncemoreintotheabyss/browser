# JSON.parse reads code units straight into heap values

`JSONParser` runs no user code, so it needs no roots until the reviver runs; nesting past 2,000 levels is a SyntaxError rather than a native stack overflow, and the reviver and `stringify` count their recursion toward `maximumNestedRuns`.
With a reviver, the parser also makes a JSON Parse Record per value (`JSONParseRecord`, with a primitive's source text), whose values and keys stay rooted while the reviver runs; without one it makes none.
