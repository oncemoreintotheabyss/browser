# The indicated part: the first element whose `id` is the fragment, else the first HTML `a` whose `name` is, tried with the fragment as is and then percent-decoded (UTF-8, invalid bytes replaced); an empty fragment or an ASCII case-insensitive `top` is the top of the document; anything else scrolls nowhere

The target's top is the highest fragment of the element or anything inside it, so an inline `a name` with text works; an element with no box scrolls nowhere.
Rejected: Foundation's `removingPercentEncoding`, which gives up on a stray `%` where the URL standard keeps it.
