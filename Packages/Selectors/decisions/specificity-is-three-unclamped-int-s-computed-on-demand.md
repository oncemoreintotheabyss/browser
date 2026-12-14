# Specificity is three unclamped `Int`s, computed on demand

The specification allows clamping but does not ask for it, and three machine words are cheap to compare.
`ComplexSelector.specificity` walks the selector each time, so Style should keep the result next to the rule.
Rejected: storing it in `ComplexSelector`, which would make the plain data carry a derived value that every hand-built or edited selector has to keep right.
The fields are named for what they count (`identifiers`, `classes`, `types`), because the specification's A, B, and C are too short for the lint rules and say less.
