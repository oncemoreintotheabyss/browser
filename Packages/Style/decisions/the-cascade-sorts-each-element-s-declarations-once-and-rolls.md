# The cascade sorts each element's declarations once and rolls back with exclusions

For an element, every matched declaration gets a `CascadePriority` (origin and importance, then element-attached styles and layer in one number, then specificity, then order) and they are sorted once, highest first.
The first declaration of each property wins, unless it is `revert`, `revert-layer`, or `revert-rule`, which instead exclude what they roll back from the rest of the list for that property: the whole origin; the origin's declarations from the layer's normal level up ("as if no rules were specified in the current cascade layer— or between its normal and important levels"); the `style` attribute alone; or the rule.
`revert` in the user-agent origin is `unset`.
Rejected: a pass per origin and layer, which repeats the sort for the rare keyword.
