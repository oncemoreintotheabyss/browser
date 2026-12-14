# Comments and white space are not returned

The engine has no use for them; the one fact the grammar needs is `isPrecededByLineTerminator`.
Rejected: trivia tokens or a trivia list on each token (cost on every token, no consumer).
