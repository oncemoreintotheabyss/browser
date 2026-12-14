# After a syntax error the parser skips to the `;` that ends the definition (the first one outside brackets) and goes on, so one parse reports an error in each broken definition

A definition with a syntax error is left out of the fragment.
A syntax error at the end of the input is placed at the last token, where the missing text belongs.
