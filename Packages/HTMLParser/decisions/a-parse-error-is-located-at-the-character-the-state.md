# A parse error is located at the character the state was looking at

A state that consumes a character reports at that character, and the end of the input is one column past the last character.
A state that finds an error without consuming (markup declaration open, named character reference, numeric character reference end) reports at the next character.
The specification does not define locations; this is what html5lib-tests expects.
