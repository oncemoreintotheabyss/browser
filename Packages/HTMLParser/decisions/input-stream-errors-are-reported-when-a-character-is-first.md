# Input stream errors are reported when a character is first consumed

They are found in the same pass as tokenization instead of a separate pass over the input, and come out in input order with the tokenizer's own errors.
When a state reports an error at the next character without consuming it, that character is checked first.
