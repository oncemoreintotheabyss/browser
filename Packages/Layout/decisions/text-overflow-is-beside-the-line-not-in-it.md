# text-overflow is beside the line, not in it

A line that `text-overflow` cuts short keeps all its children where they are, and says in `LineFragment.truncation` which part of it is visible and which marks go beside it.

Cutting the text fragments themselves was rejected.
The spec says "Ellipsing only affects rendering and must not affect layout nor dispatching of pointer events", and hit testing, selection, and copying all read the line's children: with the hidden text gone they would lose it.
The marks are apart from the children for the same reason: an ellipsis is not text of the document.

An anonymous block takes the `text-overflow` of the block container around it through the box tree (`Box.lineOverflow`), not through its style, because the property is not inherited and a style that said otherwise would reach the elements inside.
