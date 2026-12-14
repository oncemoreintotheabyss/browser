# A `var` with an initializer, or in a `for-in` or `for-of` head, is also a write reference

The initializer assigns by name, so it lands on whatever the name resolves to there: a `catch` parameter (`catch (e) { var e = 1 }`) or a `with` object's property.
`let`, `const`, and parameters initialize their own binding and are not references.
