# `@` is a punctuator, for the decorators proposal

Decorators are a stage 3 proposal, not part of ECMA-262, but test262 tests them and every shipping engine is adding them.
`JSPunctuator.atSign` is scanned everywhere a punctuator may start; whether `@` may appear at a given place is the parser's question, as it is for every other punctuator.
Rejected: keeping `@` an unexpected character until JSParser parses decorators in the same change, because a change to two packages is two pull requests.
Until JSParser parses decorators, a stray `@` is a syntax error from the parser rather than a lexical error from the lexer.
