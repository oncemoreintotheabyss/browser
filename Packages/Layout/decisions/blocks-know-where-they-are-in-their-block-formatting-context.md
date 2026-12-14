# Blocks know where they are in their block formatting context

Each block is laid out with a `FlowPosition`: the left edge of its containing block, and, instead of its top border edge (which depends on margins inside it that may collapse with its own), where the margins adjoining its top margin start and which margins they are.
Its top border edge is then that start plus all of them collapsed together.
A block passes the same thing on to its first child when their top margins adjoin, so the first child with a border, padding, a line, or clearance settles where every box in the chain is, in one pass.
Coordinates are the block formatting context's: from the top-left corner of the border box of the box that establishes it; each such box starts its own `FloatContext` and its own coordinates, and its contents do not depend on where it is.
Fragments stay relative to their parent.

Rejected: what the previous Decisions here suggested, laying a block out where its own margin would put it and again when the margins of its children turn out to move it.
That lays a block out twice per level of nesting in the worst case, and gets clearance wrong, since the hypothetical position of section 9.5.2 depends on margins further up.
Rejected too: Blink's approach of resolving positions lazily and abandoning layouts, which needs mutable layout state per box.

Blocks are still laid out once each, except a box that establishes a block formatting context beside floats (once more for each width it is tried at) and a block with `clear` when there are floats to clear (once more for its hypothetical position).
