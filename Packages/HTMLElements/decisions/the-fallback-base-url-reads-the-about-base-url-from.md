# The fallback base URL reads the about base URL from the tree

For an `about:srcdoc` or `about:blank` document, the fallback base URL is the document's about base URL, which DOM stores as a string and whoever creates the document sets.
Rejected: a container or creator passed to every getter, or a protocol naming one, which the standard dropped for the stored about base URL.
A `srcdoc` document without one, which the standard asserts cannot happen, falls back to its URL.
