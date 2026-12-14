# Computed styles share storage by writing only changes, and siblings share whole styles

`ComputedStyle(inheritingFrom:)` shares the parent's inherited groups and the initial non-inherited ones; every write goes through `update(_:to:)`, which writes only a different value, so a group is copied only when it really changes.
On top, a cache keyed by the parent's computed values, the matched rules with their specificities, and the container's display gives elements without a `style` attribute the very same `ComputedElement` as an earlier element with the same inputs, so siblings that match the same rules share all their groups.
Rejected: interning finished styles by hash, which costs a full hash per element and saves no computation.
