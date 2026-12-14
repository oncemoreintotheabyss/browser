# Identifier and string serialization live here, as `CSSSerialization`

The CSSOM defines them, not CSS Syntax, but they are the tokenizer's rules for names and strings run backwards, and Selectors and Style both need them to serialize what they parsed.
Rejected: a copy in each of those packages, and a CSSOM package of its own for two functions.
