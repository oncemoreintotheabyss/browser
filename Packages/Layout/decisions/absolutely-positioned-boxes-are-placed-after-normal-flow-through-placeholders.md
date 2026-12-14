# Absolutely positioned boxes are placed after normal flow, through placeholders

An absolutely positioned box depends on its containing block's size, which is known only once everything in flow inside it is laid out, and on its static position, which is somewhere inside that, relative to fragments that later move (relative offsets, floats settling, `text-align`).
So normal flow leaves a placeholder fragment where the box would have been, and lays out nothing else for it; when the whole tree is done, `AbsolutePositioning` finds each placeholder in document order with its absolute position and its ancestors, takes it out, lays the box out against its containing block, and inserts the fragment as a child of the containing block's fragment.
Rejected: carrying static positions up through every place that sets a fragment's origin (there are many, and `ProvisionalFloats` moves fragments after the fact); laying positioned boxes out when their containing block finishes (the static position is not final until the containing block's parent places it); a child of the placeholder's parent (Paint would then clip it by ancestors outside its containing block chain).

Where the box goes among its containing block's children is its placeholder's place, or right after the child that held the placeholder, so positioned boxes stay close to tree order for painting.
A box placed after a child is painted after positioned boxes later in that child: a known difference from tree order that only shows when two positioned boxes with `z-index: auto` overlap.

Static positions: a block-level box's is where the next block would go, below the margins gathered so far collapsed (not its own, which section 10.6.4 adds), or the container's content top while those margins still collapse through it; the placeholder is as wide as the container's content box, so its right edge is the static position for `right`.
A box among inline content takes its place on the line at the top of the line box, whatever its `display` was before Style blockified it (the original value is not in the computed style); on a line that does not exist, at the start of the line.
The direction that picks `left` or `right` for a box with both `auto` is the box's own, which it inherits from the element section 10.3.7 names unless it sets one.
A positioned inline box's containing block is the bounding box of its first and last pieces' padding boxes, and the positioned box becomes a child of the piece it was met in.

Sizes are solved before places: the width (as given, between the insets, or shrink-to-fit), clamped by `max-width` and `min-width`, then the equation with that width as given, which is what section 10.4's "rules above are applied again" comes to.
The same down, with the content height from laying the box out (`BlockLayout.layout(width:height:)`).
