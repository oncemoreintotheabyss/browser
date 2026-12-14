# A contextual keyword is syntax only if it is written without escapes

; a reserved word written with escapes is still not an identifier.
`JSParser.keyword` returns nil for an escaped word, and `checkIdentifier` looks at the word itself.
