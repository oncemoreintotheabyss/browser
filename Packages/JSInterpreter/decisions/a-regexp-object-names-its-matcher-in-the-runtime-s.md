# A RegExp object names its matcher in the runtime's `RegExpMatcherTable`

A compiled `JSRegExpMatcher` is Swift data the heap cannot hold, so [[RegExpMatcher]] is a position in a table keyed by source and flags; RegExp objects made from one literal, or the same pattern, share a matcher, and evaluating a literal compiles nothing after the first time.
Matchers are never freed, so a program that builds endless distinct patterns grows the table; a table weak in its objects is the fix if that matters.
