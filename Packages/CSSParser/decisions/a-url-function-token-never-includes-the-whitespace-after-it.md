# A `url(` function token never includes the whitespace after it

For `url(  "x")` the specification's "consume an ident-like token" consumes all but one of the whitespace code points into the function token.
We leave them all for the whitespace token that follows.
The sequence of token kinds is identical; only the source ranges differ, and a function token whose range is exactly `url(` is what a consumer slicing the source expects.
The corpus expects this too.
Rejected: following the wording to the letter and keeping two corpus cases as permanent expected failures.
