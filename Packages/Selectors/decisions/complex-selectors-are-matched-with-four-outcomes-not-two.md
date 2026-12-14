# Complex selectors are matched with four outcomes, not two

`matched`, `mismatched`, `noSiblingMatches`, and `noCandidateMatches`, after the scheme WebKit and Blink use: when a failure is about the ancestors of an element, the loop over its siblings stops, and when it is about nothing left to try, the loop over ancestors stops.
Without it `a b c d` backtracks exponentially on deep trees.
