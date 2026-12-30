# How the page chooses a scroll snap position

CSS Scroll Snap 1 leaves the choice to the user agent within some rules (section 6.2).
`PageSnapping` makes it, a pure calculation that drags, keys, and jumps share, so tests can check it without a scroll view.
`SnappingScroll` hands a drag's or a fling's end to it through SwiftUI's `ScrollTargetBehavior`.

What the specification does not settle:

- A `proximity` page snaps when it would rest within a third of the snapport of a position.
- A swipe of up to a third of the snapport may return to where it started; a longer one goes on in its direction, however far the next position is, so a reader is never trapped at one.
- An arrow key never returns to where it started, so on a `mandatory` page it goes to the next position.
- Home, End, and fragments snap to the nearest position on a `mandatory` page, and are left where they are on a `proximity` page, which may do either.

A third is a starting guess, not measured.

Rejected: SwiftUI's `viewAligned` and `paging` behaviors.
They align the scroll view's own subviews, and the page is one canvas; and they know nothing of `scroll-padding`, areas taller than the view, or `scroll-snap-stop`.
