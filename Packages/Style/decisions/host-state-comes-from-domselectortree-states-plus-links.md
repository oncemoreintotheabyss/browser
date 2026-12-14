# Host state comes from `DOMSelectorTree.states`, plus links

`:link` and `:any-link` match HTML `a` and `area` with `href` (nothing is visited), `:defined` matches everything but autonomous custom elements, and every other state (hover, focus, checked, enabled) is whatever the embedder passes.
`dir=auto` is treated as no `dir`.

The embedder describes interaction with an `InteractionState`, and Style spreads it as HTML says: `:hover` and `:active` on the element and every ancestor element (in the DOM tree; there is no shadow DOM, so it is the flat tree), `:focus-within` on the focused element and its ancestors, `:focus-visible` only when the embedder says the focus is visible (it knows whether the keyboard moved it), and `:target` on the target alone.
The label of a hovered control is not hovered yet: there are no form controls.
`RuleSet.usesState` is collected while selectors are filed, from every pseudo-class anywhere in them (`:is()`, `:not()`, `:where()`, `:has()`, `of S`, and after `::before`, `::after`, and `::marker`), so a page without `:hover` rules restyles for nothing when the pointer moves.
Rejected: restyling only the elements whose matched rules change, which needs invalidation sets per state (Blink's approach); the whole document is styled again when a used state changes, which costs about 5 ms on a 137 KB page in a release build.
Rejected too: walking the selectors in `Selectors`, which would be a contract addition to save Style one file.
