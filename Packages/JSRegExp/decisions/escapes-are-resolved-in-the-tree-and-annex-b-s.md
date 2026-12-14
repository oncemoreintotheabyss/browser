# Escapes are resolved in the tree, and Annex B's fallbacks happen in the parser

`\x41` is `.character(0x41)`; `[\d-z]` without `u` is the three operands of CharacterRangeOrUnion (B.1.2.8.1); `\c` with no control letter is a `\` character.
A consumer never needs to know how a character was written.
