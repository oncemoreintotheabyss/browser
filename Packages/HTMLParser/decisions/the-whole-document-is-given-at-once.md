# The whole document is given at once

`HTMLTokenizer.init` takes the full text.
Rejected for now: incremental input (network chunks, `document.write()`), which needs the tokenizer to suspend in the middle of a lookahead.
The pull-based `nextToken()` was chosen so that adding an "append more input" call later does not change how tokens are read.
