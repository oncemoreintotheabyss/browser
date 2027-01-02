# Clamped lines stay in the fragment tree

What comes after a clamp point is laid out as if nothing were cut, and its outermost fragments are marked `isSuppressed`.
CSS Overflow 4, section 5.3.1, hides such content from view only: "it remains part of sequential focus navigation, and remains exposed through the accessibility tree".
Stopping layout at the last line that shows was rejected: the text after it would have no fragments at all.

Only the outermost fragment is marked, and painting and hit testing walk `shownChildren`.
A mark on every fragment would have to be spread through subtrees already laid out.

Lines are counted in `FloatContext`, since only the lines of one block formatting context count and that context already travels with the floats.
A box that is laid out again to find its place restores its floats, and so the count with them.

When the last line's first word does not fit beside the ellipsis, the line is the ellipsis alone.
