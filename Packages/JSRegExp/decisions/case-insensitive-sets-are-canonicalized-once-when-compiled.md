# Case-insensitive sets are canonicalized once, when compiled

CharacterSetMatcher asks whether some character of the set canonicalizes to Canonicalize(ch); the compiler maps the set through Canonicalize (only the about 1,400 characters Canonicalize changes need work) so a match is one Canonicalize and one binary search.
The tables of changed characters are built once from ICU: simple case folding over all code points for `u` and `v`, and the toUppercase rule over all code units without.
