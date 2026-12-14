# Floats are children of their containing block's fragment

A float's fragment is a child of the fragment of the block container it is in, in document order among its blocks, or after the line it was met on.
Rejected: a child of the inline box it is inside (an inline box broken across lines has no one fragment to hold it, and Paint paints floats whole in their own step anyway) and a child of the line (a float is not on a line: it only shortens it).
Paint finds floats from `ComputedStyle.float`, which is already how it paints them.
