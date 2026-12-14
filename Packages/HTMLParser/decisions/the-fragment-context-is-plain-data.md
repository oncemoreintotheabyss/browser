# The fragment context is plain data

`HTMLFragmentContext` carries what the algorithm reads from the context element: namespace, local name, attributes (for the `annotation-xml` integration point check), whether there is a `form` ancestor, and the document mode.
The form element pointer only needs to be non-null in a fragment, so the ancestor form is a sentinel identifier that never appears in an event.
Rejected: taking an `HTMLNodeID` for the form, which the consumer would have to invent.
