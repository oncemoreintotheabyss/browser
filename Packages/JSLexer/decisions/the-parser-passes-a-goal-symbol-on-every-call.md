# The parser passes a goal symbol on every call

(`nextToken(goal:)`).
This is the specification's own model.
Rejected: always lexing `/` as a punctuator and offering a "rescan as regular expression" call (two code paths, and easy to get wrong for `}` in templates).
