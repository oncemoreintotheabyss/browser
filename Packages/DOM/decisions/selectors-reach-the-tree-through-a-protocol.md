# Selectors reach the tree through a protocol

Chosen: `matches(_:selector:)` and `closest(_:matching:)` take any `ElementSelector`, a one-method protocol this package defines: given an element, the scoping root, and the tree, say whether it matches.
The tree decides which elements are tried (the element, then each ancestor that is an element) and keeps the original element as the scoping root throughout; the selector does the rest.
Both are generic, not existential, so the selector's matching is specialized.

How the bindings will connect it: the Bindings package depends on DOM and Selectors.
For `el.matches(text)` it parses `text` with `SelectorParser.parseSelectorList(_:)`, throws `DOMError.syntax` when that returns nil, and passes a small struct holding the `SelectorList` that conforms to `ElementSelector` by wrapping the tree in a `SelectorTree` conformance (the one in Selectors' tests, `DOMSelectorTree`, to copy) and asking a `SelectorMatcher` with `scope` set to the scoping root.
`querySelector` will go the same way.

Rejected: DOM depending on Selectors (Selectors' tests already depend on DOM, and the plan keeps DOM a leaf), and taking a closure (a protocol names the scoping root and documents the contract).
Added `DOMError.syntax` for the bindings and for `insertAdjacentElement`'s position.
