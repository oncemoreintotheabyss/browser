# Zoom scales used lengths, in one pass over the styled tree

CSS Viewport 1 section 4 pre-multiplies the used value of a property by the effective zoom "before any other steps in the used value stage", and says that computed values are not scaled: `getComputedStyle()` returns the unscaled length.
So Style does not scale, and Layout and Paint do, each by calling `StyledTree.zoomed()` on the tree it is given.
A length that inherits is scaled by the zoom of the element it ends up on, which is why the computed value has to stay as it was.

`zoomed()` is here because Layout and Paint must scale alike, and so must anything else that compares a style's length with a laid-out box.
It leaves each style's `zoom` as the effective zoom, its used value, for an image's natural size, which is not in the style.
Calling it on a tree it made returns the tree as it is.

Scaling in Style was rejected: a computed value would then have two forms, and every reader of computed values would have to divide.
Scaling each length where Layout and Paint read it was rejected: there are hundreds of reads, and one missed is a box of the wrong size.
Painting a zoomed element through a transform was rejected: `zoom` changes layout, as `transform` does not.
