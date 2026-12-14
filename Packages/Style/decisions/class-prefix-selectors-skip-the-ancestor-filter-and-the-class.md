# Class prefix selectors skip the ancestor filter and the class buckets

`.foo-*` names no whole class, so a rule whose subject has one is filed by its other parts (or as universal), and a prefix in an ancestor compound adds no hash to `AncestorFilter.ancestorHashes`: the filter stays a necessary condition, only a weaker one for that selector.
Rejected: hashing each class's prefixes into the filter, which costs every element a hash per prefix length of every class for a selector few pages use.
