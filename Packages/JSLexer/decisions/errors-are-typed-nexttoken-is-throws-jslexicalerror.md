# Errors are typed: `nextToken` is `throws(JSLexicalError)`

, and a throw restores the lexer's position.
Rejected: an `invalid` token kind (every consumer would have to remember to check for it).
