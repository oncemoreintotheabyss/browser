# A fragment's root is `HTMLNodeID.document`

The specification parses a fragment inside an `html` element and redirects insertions into that element to the fragment.
The builder gives its root `html` entry the document identifier and never creates it, so every insertion into the root names the consumer's fragment root directly, and there is no `closeElement` or `addAttributes` for it.
Rejected: creating the `html` element and telling the consumer to unwrap it.
