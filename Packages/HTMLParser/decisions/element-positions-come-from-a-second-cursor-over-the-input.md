# Element positions come from a second cursor over the input

The tokenizer records the offset of the `<` of the start tag it is building (`startTagOffset`), and the builder turns offsets into lines and columns with its own copy of the input stream, which shares storage with the tokenizer's.
Start tags and tree construction errors are located in input order, so the input is walked once.
Rejected: a position on every `HTMLToken` (changes the tokenizer's contract and its tests), and using the tokenizer's own cursor (it serves the tokenizer's errors, which are located out of step with tags).
