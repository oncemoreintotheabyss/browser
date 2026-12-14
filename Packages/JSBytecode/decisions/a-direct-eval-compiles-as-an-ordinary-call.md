# A direct `eval` compiles as an ordinary call

The analysis already treats everything a direct `eval` could see as captured; what is missing is a parse mode for eval code (see JSParser's "What the compiler will still need").
Until then `eval(...)` behaves as an indirect eval would.
