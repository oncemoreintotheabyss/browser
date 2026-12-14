# Identifier names are one token kind, `identifierName`, with an optional `JSKeyword` label

The lexical grammar has no keywords; `a.class`, `yield`, `await`, `let` and friends depend on context.
Rejected: separate keyword token kinds (the parser would have to undo them for property names).
