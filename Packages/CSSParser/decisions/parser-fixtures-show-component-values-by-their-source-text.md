# Parser fixtures show component values by their source text

A `.parsed` file has one line per rule or declaration, and each prelude or value item is written as what it is and the text it covers.
That shows where the parser drew every line; the tokens inside are the tokenizer fixtures' business.
Rejected: dumping every token of every value, which buries the structure.
