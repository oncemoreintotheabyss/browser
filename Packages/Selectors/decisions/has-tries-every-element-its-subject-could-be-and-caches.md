# `:has()` tries every element its subject could be, and caches nothing

A relative selector is matched right to left from each candidate, with one extra check at its left end: that the first compound selector is related to the anchor by the leading combinator.
Candidates are the anchor's descendants, or its following siblings and their descendants, narrowed to children or siblings when the selector is a single compound.
Correct and simple; a page with `:has()` on many elements will want the ancestor filters browsers use, which belong with Style's invalidation.
