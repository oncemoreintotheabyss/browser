# Grouped, shared, copy-on-write storage behind flat members

A `ComputedStyle` is ten references to groups of properties (`BoxGroup`, `SizeGroup`, `SpacingGroup`, `BorderGroup`, `BackgroundGroup`, `DecorationGroup`, `FlexGroup`, `GridGroup`, `FontGroup`, `TextGroup`), each behind `Shared`, a small copy-on-write box.
The public members are flat (`style.marginTop`) and say nothing about the groups.

Evaluated against a flat struct with one stored field per property:

- A flat struct is the simplest thing and is what the public API looks like.
  But every element then owns every property: hundreds of bytes each now, kilobytes at a few hundred properties, times every element, and copying a style to change one property copies all of it.
- Grouped and shared, an element that sets nothing shares all nine initial groups; a child that changes no inherited property shares its parent's two inherited groups by copying two pointers, which makes `init(inheritingFrom:)` constant time; and equality checks a pointer before it compares values.
  This is how WebKit (`RenderStyle`'s `StyleRareNonInheritedData` and friends), Blink (`ComputedStyle` groups), and Gecko (style structs) hold computed styles.
- The cost is one allocation when a group first differs, an indirection per read, and a class with `@unchecked Sendable` inside `Shared`.
  It is sound because the stored value is only written while exactly one `Shared` holds the reference.

Because the members are flat, regrouping (splitting rare properties from common ones once there are measurements) changes no caller.
Rejected: exposing the groups (`style.box.display`), which would make the grouping part of the contract.
Rejected: a dictionary keyed by property with type-erased values, which loses the typed members and costs a hash per read.

Inherited and non-inherited properties never share a group.
That is what lets inheritance be a copy of two references, and it is why a new inherited property must go in an inherited group.
