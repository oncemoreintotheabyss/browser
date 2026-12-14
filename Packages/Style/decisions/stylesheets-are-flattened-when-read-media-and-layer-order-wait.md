# Stylesheets are flattened when read; `@media` and layer order wait for the document

Nesting, `@supports`, and `@namespace` do not depend on the document, so reading a stylesheet resolves them: a `Stylesheet` is a flat list of style rules with `&` already replaced (`parseNestedSelectorList` then `replacingNestingSelector`, as `Selectors` asks), and a nested declarations rule takes its parent's selectors (CSS Nesting 1, section 5: it "matches the exact same elements and pseudo-elements as its parent style rule, with the same specificity behavior").
`@media` conditions and `@layer` statements are kept in order, because the layer order can depend on which media queries match (CSS Cascading and Inheritance 5, section 6.4.3).
Rejected: keeping the rule tree, which every consumer would walk the same way.
