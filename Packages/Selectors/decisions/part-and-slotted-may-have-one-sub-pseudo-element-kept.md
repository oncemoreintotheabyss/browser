# `::part()` and `::slotted()` may have one sub-pseudo-element, kept in `PseudoElementSelector.subPseudoElement`, with nothing after it

(issue 1100). wpt wants `::part(foo)::before` and `::part(inner):state(bar)::before`, and nothing after the second (`::before:state(foo)` is invalid).
Allowed there: the pseudo-elements an element has (`::before`, `::after`, `::marker`, `::placeholder`, `::file-selector-button`, `::first-line`, `::first-letter`), the same for both, though CSS Scoping only names the tree-abiding ones after `::slotted()`.
After `::part()` any pseudo-class but the tree-structural ones and `:has()` may follow (CSS Shadow Parts, section 4.2); after `::slotted()`, none, as wpt expects.
The arguments of `:host()`, `:host-context()`, and `::slotted()` are compound selectors, and so are the arguments of `:is()`, `:where()`, and `:not()` inside them, which makes `:host(:is(div .foo))` forgive `div .foo`; `:has()` inside starts afresh.
Rejected: a list of pseudo-elements per complex selector, a shape Style would have to walk for a chain nothing allows to be longer than two.
`:has-slotted` is a separate, tentative proposal and is not parsed.
