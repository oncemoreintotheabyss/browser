# The link between a URL and its `URLSearchParams` (issue 816) belongs to the JavaScript bindings, which hold both as objects with identity; WebURL needs no API for it

The standard's update steps are the `search` setter given the list's serialization (`url.attributes.search = params.serialized`): the serializer's output holds nothing the query state would encode, and the empty string sets the query to null and strips an opaque path's trailing spaces, as the update steps do.
The other direction parses the query with `URLSearchParams("?" + query)`, because that initializer drops one leading `?`, which a query may start with.
`Tests/WebURLTests/Support/LinkedURL.swift` is that link, for the ported subtests.
Rejected: a package over WebURL and FormEncoding, for two lines a binding writes anyway; and a query-setting method on `WebURL`, which would duplicate the `search` setter.
