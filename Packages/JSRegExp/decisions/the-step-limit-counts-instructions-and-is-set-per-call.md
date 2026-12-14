# The step limit counts instructions and is set per call by the embedder

`stepLimit: nil` means none.
A step is one instruction, one character of a greedy run, or one backtrack; the limit covers a whole `exec` search.
Reaching it throws `JSRegExpStepLimitExceeded` and the embedder decides what a script sees.
Rejected: a fixed limit in the package (the right number depends on the host), and a time limit (not reproducible).
