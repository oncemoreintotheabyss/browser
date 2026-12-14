# The hyperlink's URL is computed on each read

The standard stores an element's URL and sets it again whenever `href`, the node document, or the document base URL changes.
Parsing `href` against the base URL on every read gives the same answers with no state to keep in step, and nothing here watches the tree for those changes.
Rejected for now: a cache per element, which needs the change log; add one when profiling asks.
The base URL is computed the same way, from the first `base` element with an `href` in tree order.
