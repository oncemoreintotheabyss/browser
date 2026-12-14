# The tokenizer is pulled, one token per call

Tree construction has to change tokenizer state between tokens, and with a pull API the tokenizer cannot have run ahead.
Rejected: a callback or delegate per token, and returning an array of all tokens.
