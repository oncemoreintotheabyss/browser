# The step limit counts instructions and is set per call by the embedder

`stepLimit: nil` means none.
A step is one instruction, one character of a greedy run, or one backtrack; the limit covers a whole `exec` search.
Reaching it throws `JSRegExpStepLimitExceeded` and the embedder decides what a script sees.
`JSRegExpMatcher.defaultStepLimit` is the number for patterns that come from pages: JavaScriptCore's `matchLimit` in `Yarr.h`, 100 million since WebKit bug 200190.
It lives here so the `RegExp` built-ins and URLPattern use one number, and each still passes it per call.
Yarr counts match calls and backtracks, not instructions, so the same pattern reaches our limit after less work than it reaches JavaScriptCore's; the number is Safari's, the unit is ours.
JavaScriptCore's interpreter and JIT both end a search that reaches the limit as no match (`offsetNoMatch`, `ErrorNoMatch`), with no exception; an embedder that follows Safari does the same.
Rejected: a limit that applies without the embedder asking (tests and tools match without one), and a time limit (not reproducible).
