# Map and Set keep their entries in place and never compact

`values` holds the entries in insertion order and `positions` finds a key's place; keys are canonicalized first (-0 as +0, a string as its atom), so SameValueZero is identity and a Swift dictionary does the lookup.
A deleted entry becomes `.empty` where it was, and `clear` empties every entry rather than the array, so an iterator's position stays right through any change and sees entries added later.
The cost is that a Map with heavy churn grows until it is collected; compacting when no iterator is live is the fix when profiles ask.
