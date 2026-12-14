# JSON keys are CSS property names, absent means initial, and unknown keys are errors

`DisplayList` uses the compiler's `Codable` everywhere and requires every key.
Here that would make a fixture unwritable: 56 properties per element, most of them at their initial value, and compiler-made enum JSON such as `{ "lengthPercentage": { "_0": { "length": { "pixels": 8 } } } }`.
So this package writes its own coding, and pays for it with `EveryPropertyTests`, which pins each property's form.

- Keys are the CSS names (`"margin-top"`), so a fixture reads like CSS and `StyleProperty` is both the list of properties and the coding key.
- An absent property is its initial value, and encoding leaves out initial values.
  Rejected: absent means inherited from the parent.
  Decoding a style would then depend on where it sits in a tree, and a fixture would no longer show the computed values the contract is about.
- Since absent keys are allowed, a misspelled key would be silently dropped.
  `UnknownKeys` makes it an error instead, for styles and for tree nodes.
- Lengths are bare numbers and keywords are bare strings; only percentages and the few values that carry something else are objects.
