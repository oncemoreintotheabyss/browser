# The end of the input is `nil`, and code points are `Unicode.Scalar`

This lets the tokenizer be written with literals (`input.peek() == "/"`) and read like the specification.
Rejected: `UInt32` with a sentinel value, which is no faster in practice and needs a named constant for every code point.
