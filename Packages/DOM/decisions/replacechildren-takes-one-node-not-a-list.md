# `replaceChildren` takes one node, not a list

The standard's `replaceChildren(...nodes)` first converts its arguments (nodes and strings) into a single node, wrapping several in a document fragment.
That conversion was first left to the bindings, so `replaceChildren(of:with:)` takes the already-converted node or nil.
It now also lives here (`NodeOrString`, and the list forms of `prepend`, `append`, `replaceChildren`, `insert(_:before:)`, `insert(_:after:)`, and `replace(_:with:)`), because `before`, `after`, and `replaceWith` pick their reference sibling before converting, which the bindings cannot do in one call.
An empty list converts to nil rather than an empty fragment; inserting an empty fragment changes nothing, so the two behave the same.
Its validity check excludes all of the parent's current children, as the standard now says, so replacing a document's doctype and element in one call works.
