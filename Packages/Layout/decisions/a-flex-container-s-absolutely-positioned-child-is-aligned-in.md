# A flex container's absolutely positioned child is aligned in its content box after layout

`FlexLayout` leaves a point placeholder for each absolutely positioned child, and `AbsolutePositioning` sees that the placeholder's parent fragment is a flex container's: it takes the container's finished content box as the static-position rectangle and `FlexStaticPosition` says where in it the box goes on each axis (start, center, or end).
The box is then sized and placed by the usual equations, with CSS Positioned Layout 3's insets for an `auto` pair: the static position at the start or the end, or for center, the space centered on the rectangle's center out to the nearer containing block edge.
So the alignment needs the box's own size, which is known only when it is laid out, and the container's used size, which is known only after its block is done; doing it in the pass after normal flow has both.
Alignment is unsafe by default, as browsers do: a box bigger than the content box sticks out on both sides when centered and at the start when aligned to the end.
With `safe` (on `justify-content` or the child's `align-self`), a box bigger than the space those insets leave it, its inset-modified containing block, goes to that space's start by the writing mode, which is how w3c/csswg-drafts#11934 judges overflow against the containing block rather than the flex container.
`space-between` and `stretch` fall back to the start, `space-around` and `space-evenly` to the center, as for a sole item.
Rejected: placing the box inside `FlexLayout` (the container's height is not final there, and absolutely positioned boxes would get a second layout path), and carrying the alignment in the placeholder fragment (a contract type for Paint).
