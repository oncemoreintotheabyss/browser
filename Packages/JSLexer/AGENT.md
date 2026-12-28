# JSLexer

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

JSLexer implements the lexical grammar of ECMAScript ([ECMA-262, "ECMAScript Language: Lexical Grammar"](https://tc39.es/ecma262/#sec-ecmascript-language-lexical-grammar)) plus the lexical parts of Annex B (HTML-like comments, legacy octal literals and escapes).
It turns source text into tokens: identifier names, private identifiers, punctuators, numeric literals, string literals, template pieces, and regular expression literals.
It skips white space, line terminators, and comments, and reports whether a line terminator came before each token.

It does not decide anything that needs syntactic context.
It does not know strict mode, does not decide whether a word is reserved, does not validate regular expression patterns or flags, and does not choose the goal symbol.
Those belong to JSParser (J2) and JSRegExp (J7).

## Contract

Everything public is in `Sources/JSLexer/` and is a `Sendable` value type.
JSParser is the consumer.

- `JSLexer(source:sourceType:)` holds the source and a position.
  `JSLexer(codeUnits:sourceType:)` takes the source as UTF-16 code units, which may hold lone surrogates (the source of `eval`); it keeps them as generalized UTF-8, so offsets are still byte offsets, three for a lone surrogate.
  A lone surrogate is kept in string literal values, template cooked and raw strings, and regular expression bodies, and is an `unexpectedCharacter` anywhere a token starts.
  `nextToken(goal:)` returns the next `JSToken` or throws a `JSLexicalError`.
  `position` is where it will look next.
- `JSLexicalGoal` is the goal symbol the parser passes for each token: `inputElementDiv`, `inputElementRegExp`, `inputElementRegExpOrTemplateTail`, `inputElementTemplateTail`.
- `JSSourceType` is `script` or `module`.
  It only switches HTML-like comments on or off.
- `JSToken` is a `JSTokenKind`, a start `JSSourcePosition`, an end offset, and `isPrecededByLineTerminator`.
- `JSTokenKind` cases carry decoded values: `JSIdentifierName` (with an optional `JSKeyword`), `JSPunctuator`, `JSNumericLiteral`, `JSStringLiteral`, `JSTemplateElement`, `JSRegularExpressionLiteral` (its `body` as UTF-16 code units).
- `JSLexicalError` is a `Kind` and a `JSSourcePosition`.
  Every lexical error is an ECMAScript `SyntaxError`.

How the parser is expected to use it:

- Pass `inputElementRegExp` where an expression may start and `inputElementDiv` after one.
  Inside a template substitution, when the next `}` would close the substitution, pass the `...TemplateTail` variant of the same goal.
- The lexer is a value.
  To look ahead or to rescan under another goal, copy it and discard the copy.
  A copy shares the source bytes.
- After a throw the lexer is where it was before the call, so the parser can retry under another goal.
- Strict mode errors are the parser's: check `JSNumericLiteral.notation` for `legacyOctal` and `nonOctalDecimal`, and `JSStringLiteral.containsLegacyOctalEscape`.
- A keyword written with an escape (`if`) still has `keyword` set, with `containsEscape` true.
  The parser rejects it where the word is reserved.
- A template piece with an invalid escape has `cooked == nil`.
  That is an error only in an untagged template.

The package consumes nothing from other packages.

## Conformance

The suite is [test262](https://github.com/tc39/test262), fetched by `script/bootstrap` at a pinned commit into `Suites/test262`.
Only `test/language` and `test/annexB/language` are fetched: the folders that exercise syntax.
`test/built-ins`, `test/intl402`, and `test/staging` are not; they test the library, with ordinary syntax.
`script/test` runs everything, the whole of both folders with no sampling, in about ten seconds.

A lexer cannot run test262 the way an engine does, so the suite is used in two ways, both in `Tests/JSLexerTests/Test262Tests.swift`:

- **Tokenize**: every test that is not a negative syntax test (`negative: phase: parse`) must tokenize to the end without a lexical error.
  Sources flagged `module` are tokenized as Modules.
  Files with `_FIXTURE` in the name are skipped.
- **Reject**: in the directories that are about the lexical grammar (`language/comments`, `identifiers`, `line-terminators`, `literals`, `punctuators`, `white-space`, and the Annex B `comments` and `literals`), every negative syntax test must throw a lexical error.

Each runs on ConformanceRunner a directory at a time (`Support/Test262Ratchet.swift`): one row per upstream directory, and one list per directory in `Tests/ExpectedFailures/<Tokenize or Reject>/test262/test/<directory>.txt`, one file name per line.
The two checks cover the same directories, so `PackageFolders.keepingLists(under:)` keeps their lists apart.
A failure that is not listed fails the run, and so does a listed test that no longer fails, so the lists only shrink.
After a fix, `CONFORMANCE_RATCHET=tighten script/test` drops the entries that pass, and `CONFORMANCE_RATCHET=record script/test` rewrites the lists; read the diff before committing it.
The directories add up to the report's `test262 tokenize` and `test262 reject` rows.
Each counts every file its check covers, so its upstream total equals the tests run.

What is on the lists today:

- Reject: tests whose error only a parser or the regular expression compiler can find: strict mode (legacy octal), reserved words used as identifiers, keywords written with escapes, regular expression pattern and flag errors, and statements that are lexically fine but do not parse.

Tests have no parser to choose goal symbols, so `Tests/JSLexerTests/Support/ContextTrackingTokenizer.swift` guesses them from the previous tokens.
It tracks template nesting exactly and guesses regular expression versus division from what the previous token, parenthesis, or brace looks like.
A wrong guess shows up as a lexical error, which is how it is kept honest; a wrong guess that still tokenizes is not detected, which is why JSParser running test262 is the real conformance test for this package.

Tests for each token kind are fixture files in `Tests/Fixtures/<Topic>/`: a source (`.js` for a Script, `.mjs` for a Module) and the expected token listing next to it (`.tokens` appended to the name).
To add one, add the source, run `JSLEXER_RECORD_FIXTURES=1 script/test` to write the listing, then read the listing and check it against the specification before committing.
Recording never overwrites an existing listing.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
