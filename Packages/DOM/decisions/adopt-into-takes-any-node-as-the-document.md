# `adopt(_:into:)` takes any node as the document

It adopts into the given node's node document, as the creation methods treat `in:`.
Before, a non-document left nodes whose node document was not a document, which the template adopting steps would index out of range on.
Recorded as a bug fix.
