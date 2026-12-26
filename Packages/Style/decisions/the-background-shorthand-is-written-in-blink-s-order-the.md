# The background shorthand is written in Blink's order, the color last

`element.style.background` is written from its longhands layer by layer: image, position and size, repeat, attachment, origin and clip, each left out at its initial value, and the color last in the final layer; a layer with nothing to write is `none`.
Browsers disagree on the order (w3c/csswg-drafts#418), and background-valid.html accepts each engine's; background-shorthand-serialization.html expects Blink's, so Style writes that one.
The position is written whenever the size is, since a size can only follow one, and a bare offset beside an offset from an edge is anchored to `left` or `top` so the result parses back.
Rejected: the specification's order with the color first in the final layer, which the serialization tests do not accept.
