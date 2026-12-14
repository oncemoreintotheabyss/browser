# The fragment parser builds straight into a document fragment

The current standard redirects insertions into the fragment parser's root `html` element to a `DocumentFragment` of the context element's node document, and the tree builder names that root `HTMLNodeID.document`.
So nodes are created in the right document from the start, and no temporary document is made.
Then the fragment replaces the context's children (or its template contents), as the `innerHTML` setter's "replace all" does.
