# Positions are code unit indices in every mode

With `u` or `v` the matcher decodes a surrogate pair where it reads, which gives the same matches as the specification's list of code points as long as every position is a character boundary; `exec` and `match` move a start between the halves of a pair back to the pair, as RegExpBuiltinExec's "the character that was obtained from element lastIndex" says.
The built-ins then need no GetStringIndex.
