# `:has()` tries every element its subject could be, once per anchor

A relative selector is matched right to left from each candidate, with one extra check at its left end: that the first compound selector is related to the anchor by the leading combinator.
Candidates are the anchor's descendants, or its following siblings and their descendants, narrowed to children or siblings when the selector is a single compound.
The matcher remembers each answer by anchor and relative selector list (`RelativeMatchCache`), for as long as it lives, which is one pass over an unchanging tree.
Without it, a rule such as `main:has(nonexistent) span` walks the whole of `main` for every `span` in it, which made `css/selectors/invalidation/has-complexity.html` quadratic (#2060).
The cache keys on the element, so `SelectorTree.Element` is `Hashable`; both conformers name elements by `NodeID`, which already was.
Rejected: the ancestor and sibling filters browsers use to skip anchors, which belong with Style's invalidation and are not needed while each pass restyles the whole tree.
