# JSLexer

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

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

- `JSLexer(source:sourceType:)` holds the source and a position. `nextToken(goal:)` returns the next `JSToken` or throws a `JSLexicalError`. `position` is where it will look next.
- `JSLexicalGoal` is the goal symbol the parser passes for each token: `inputElementDiv`, `inputElementRegExp`, `inputElementRegExpOrTemplateTail`, `inputElementTemplateTail`.
- `JSSourceType` is `script` or `module`. It only switches HTML-like comments on or off.
- `JSToken` is a `JSTokenKind`, a start `JSSourcePosition`, an end offset, and `isPrecededByLineTerminator`.
- `JSTokenKind` cases carry decoded values: `JSIdentifierName` (with an optional `JSKeyword`), `JSPunctuator`, `JSNumericLiteral`, `JSStringLiteral`, `JSTemplateElement`, `JSRegularExpressionLiteral`.
- `JSLexicalError` is a `Kind` and a `JSSourcePosition`. Every lexical error is an ECMAScript `SyntaxError`.

How the parser is expected to use it:

- Pass `inputElementRegExp` where an expression may start and `inputElementDiv` after one. Inside a template substitution, when the next `}` would close the substitution, pass the `...TemplateTail` variant of the same goal.
- The lexer is a value. To look ahead or to rescan under another goal, copy it and discard the copy. A copy shares the source bytes.
- After a throw the lexer is where it was before the call, so the parser can retry under another goal.
- Strict mode errors are the parser's: check `JSNumericLiteral.notation` for `legacyOctal` and `nonOctalDecimal`, and `JSStringLiteral.containsLegacyOctalEscape`.
- A keyword written with an escape (`if`) still has `keyword` set, with `containsEscape` true. The parser rejects it where the word is reserved.
- A template piece with an invalid escape has `cooked == nil`. That is an error only in an untagged template.

The package consumes nothing from other packages.

## Conformance

The suite is [test262](https://github.com/tc39/test262), fetched by `script/bootstrap` at a pinned commit into `Suites/test262`.
Only `test/language` and `test/annexB/language` are fetched: the folders that exercise syntax.
`test/built-ins`, `test/intl402`, and `test/staging` are not; they test the library, with ordinary syntax.
`script/test` runs everything, the whole of both folders with no sampling, in about ten seconds.

A lexer cannot run test262 the way an engine does, so the suite is used in two ways, both in `Tests/JSLexerTests/Test262Tests.swift`:

- **Tokenize**: every test that is not a negative syntax test (`negative: phase: parse`) must tokenize to the end without a lexical error. Sources flagged `module` are tokenized as Modules. Files with `_FIXTURE` in the name are skipped.
- **Reject**: in the directories that are about the lexical grammar (`language/comments`, `identifiers`, `line-terminators`, `literals`, `punctuators`, `white-space`, and the Annex B `comments` and `literals`), every negative syntax test must throw a lexical error.

Each runs on ConformanceRunner a directory at a time (`Support/Test262Ratchet.swift`): one row per upstream directory, and one list per directory in `Tests/ExpectedFailures/<Tokenize or Reject>/test262/test/<directory>.txt`, one file name per line. The two checks cover the same directories, so `PackageFolders.keepingLists(under:)` keeps their lists apart.
A failure that is not listed fails the run, and so does a listed test that no longer fails, so the lists only shrink.
After a fix, `CONFORMANCE_RATCHET=tighten script/test` drops the entries that pass, and `CONFORMANCE_RATCHET=record script/test` rewrites the lists; read the diff before committing it.
The directories add up to the report's `test262 tokenize` and `test262 reject` rows. Each counts every file its check covers, so its upstream total equals the tests run.

What is on the lists today:

- Tokenize: the decorator tests. `@` is not a token in ECMA-262.
- Reject: tests whose error only a parser or the regular expression compiler can find: strict mode (legacy octal), reserved words used as identifiers, keywords written with escapes, regular expression pattern and flag errors, and statements that are lexically fine but do not parse.

Tests have no parser to choose goal symbols, so `Tests/JSLexerTests/Support/ContextTrackingTokenizer.swift` guesses them from the previous tokens.
It tracks template nesting exactly and guesses regular expression versus division from what the previous token, parenthesis, or brace looks like.
A wrong guess shows up as a lexical error, which is how it is kept honest; a wrong guess that still tokenizes is not detected, which is why JSParser running test262 is the real conformance test for this package.

Tests for each token kind are fixture files in `Tests/Fixtures/<Topic>/`: a source (`.js` for a Script, `.mjs` for a Module) and the expected token listing next to it (`.tokens` appended to the name).
To add one, add the source, run `JSLEXER_RECORD_FIXTURES=1 script/test` to write the listing, then read the listing and check it against the specification before committing.
Recording never overwrites an existing listing.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **A test262 file is one upstream test here, not one per mode.** The lexer tokenizes each file once, whatever modes its front matter asks for. Rejected: counting a strict and a sloppy run per file as JSParser and JSInterpreter do, which would leave half of every row out of reach of a ratchet that has no modes.

- **`JSKeyword` has `using`, as a contextual keyword.** The specification's grammar uses it (`UsingDeclaration`) although its prose list of contextual keywords does not mention it yet. Words from proposals that are not in ECMA-262 (`accessor`, `defer`, `source`) are left out.
- **`@` is not a punctuator.** Decorators are a proposal, not part of ECMA-262, so the twenty test262 decorator tests are expected failures. Add `@` in the same change that JSParser starts on decorators.
- **test262 is used as two ratchets, Tokenize and Reject**, described under Conformance. Rejected: hand-picking "purely lexical" negative tests one by one (a list to maintain by judgment); instead whole lexical directories are run and the tests that need a parser are the expected failures. Rejected: retrying a failed `/` under the other goal in the test driver (it would hide lexer bugs).
- **Only `test/language` and `test/annexB/language` are fetched.** They are where syntax is tested. Rejected: the whole suite (`built-ins` alone is larger than everything else and adds no lexical variety).
- **SwiftLint `identifier_name` is switched off for the `JSKeyword` cases only.** The case names are the keywords, and `as`, `do`, `if`, `in`, `of` are two letters. Rejected: names such as `ifKeyword`, which would make five cases unlike the other fifty.
- **Fixture tests are recorded listings, reviewed by hand.** The root rule is fixture files rather than inline content, and a lexer needs hundreds of small cases. Each is a source file plus a text listing of its tokens. Rejected: expectations written as Swift literals (long, and against the fixture rule); one big file of cases in an invented format (needs its own parser).
- **The goal-guessing tokenizer lives in the tests, not in the library.** It is a heuristic and would be wrong as a public API; the parser is the real driver. Rejected: shipping it as a convenience.
- **Comments and white space are not returned.** The engine has no use for them; the one fact the grammar needs is `isPrecededByLineTerminator`. Rejected: trivia tokens or a trivia list on each token (cost on every token, no consumer).
- **An HTML close comment (`-->`) is recognized after a line terminator in the same run of white space and comments, or before the first token of the source.** That is the current specification (`InputElementHashbangOrRegExp` includes `HTMLCloseComment`), and test262 tests it. HTML-like comments exist only when `sourceType` is `script`.
- **A hashbang comment is recognized by the lexer itself at offset 0**, under any goal. Rejected: a fifth goal case `inputElementHashbangOrRegExp`, which the parser would have to remember to pass exactly once.
- **Errors are typed: `nextToken` is `throws(JSLexicalError)`**, and a throw restores the lexer's position. Rejected: an `invalid` token kind (every consumer would have to remember to check for it).
- **Tokens carry decoded values** (identifier StringValue, number, string code units, cooked and raw template text). Simple for the parser, and correct first. Rejected for now: tokens that are only a kind and a range, with values decoded on demand; that avoids allocations and is the likely next step if profiling the parser says so.
- **String and template values are `[UInt16]`, not `String`.** ECMAScript strings are UTF-16 code unit sequences and may hold lone surrogates (`"\uD800"`), which a Swift `String` cannot.
- **Numeric literals are converted here**, to `Double` or to BigInt digits, so the parser needs no number parsing. Legacy forms are accepted and labelled in `notation`. Rejected: rejecting legacy octal in the lexer (it does not know strict mode, and a function body's `"use strict"` applies backwards to its parameters).
- **Identifier names are one token kind, `identifierName`, with an optional `JSKeyword` label.** The lexical grammar has no keywords; `a.class`, `yield`, `await`, `let` and friends depend on context. Rejected: separate keyword token kinds (the parser would have to undo them for property names).
- **Positions are UTF-8 offsets, a 1-based line, and a 0-based UTF-8 column.** The lexer scans UTF-8 bytes, so these cost nothing. Rejected: UTF-16 columns (what `Error.prototype.stack` consumers expect) computed per token; whoever needs them can derive them from the offset and the source.
- **The lexer scans a `[UInt8]` copy of the source's UTF-8.** Byte indexing is fast and a `String` guarantees well-formed UTF-8. Rejected: `String.UnicodeScalarView` (slow indexing); `Span` (cannot be stored in a copyable struct).
- **Unicode properties (`ID_Start`, `ID_Continue`, `Space_Separator`) come from the Swift standard library**, so they follow the operating system's Unicode version. Rejected: bundled tables generated from the Unicode Character Database (a build step and data to maintain; reconsider if test262 identifier tests for new Unicode versions matter).
- **The parser passes a goal symbol on every call** (`nextToken(goal:)`). This is the specification's own model. Rejected: always lexing `/` as a punctuator and offering a "rescan as regular expression" call (two code paths, and easy to get wrong for `}` in templates).
- **A lexer is a copyable struct.** Lookahead and backtracking are a copy. Rejected: a class with explicit save and restore.
