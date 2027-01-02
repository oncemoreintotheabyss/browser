# A clamped -webkit-box keeps its display

`display: -webkit-box` stays `-webkit-box` in `ComputedStyle.display`, and three computed properties say what it means: `lineClamp`, `displayWithoutWebKitBox`, and `resolvedDisplay`.

CSS Overflow 4 has the computed value change to `flow-root` when the box's lines are clamped.
Style writing that into `display` was rejected: Layout could then not tell a clamped box from a `flow-root` one with the same two properties, which must not be clamped.
`getComputedStyle()` shows the spec's value through `resolvedDisplay`.

`-webkit-line-clamp` is a property of its own, not the spec's shorthand for `max-lines`, `block-ellipsis`, and `continue`: the last two are not parsed, and almost no page uses any of the three.
`-webkit-box-orient` is its own property too, not the alias of `flex-direction` the Compatibility Standard makes it, because the clamp depends on it and that standard says the alias breaks pages.
