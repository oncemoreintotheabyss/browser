# The parser scans every token as if an expression had just ended, and rescans where one may start

A `/` or `/=` met where an expression starts is scanned again as a regular expression literal, and the `}` that ends a template substitution as a template continuation.
The lexer is a value, so the parser keeps the copy from before the token.
This satisfies the lexer's contract (a goal symbol on every call) without the parser having to predict the goal before it has looked at the token.
Rejected: choosing the goal up front from the previous token, which is the guessing the lexer's tests had to do.
