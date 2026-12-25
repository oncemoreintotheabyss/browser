# CSSParser

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

This package implements [CSS Syntax Module Level 3](https://drafts.csswg.org/css-syntax-3/): turning the text of a stylesheet into tokens, and tokens into rules, declarations, and component values.
It takes text that is already decoded; `CSSStylesheetDecoding` decodes a fetched stylesheet's bytes first (section 3.2), with TextEncoding.
It does not know what any property, selector, or at-rule means: that belongs to the packages that build on its output (Selectors, Style).

## Contract

Exposed, all `Sendable` plain data:

- `CSSToken`: a token's `kind` and its `sourceRange`, the UTF-8 offsets into the original text.
- `CSSToken.Kind`: one case per token type of the specification, with the values the specification gives that type.
- `CSSNumericValue`: the value, integer flag, and sign character of a number, percentage, or dimension.
- `CSSParseError`: the kind and UTF-8 offset of a parse error.
  `CSSTokenizer.parseErrors` lists the ones met so far.
- `CSSTokenizer`: created with a `String`; `nextToken(unicodeRangesAllowed:)` is the specification's "consume a token" with its "unicode ranges allowed" flag, and `remainingTokens()` is every token up to the end of the input.

- `CSSSyntaxParser`: created with a `String`; its `parse...` methods are the specification's parser entry points, and `parseErrors` lists the tokenizer's and the parser's errors.
- `CSSRule`, `CSSAtRule`, `CSSQualifiedRule`, `CSSDeclaration`, `CSSComponentValue`, `CSSFunction`, `CSSSimpleBlock`: what the parser produces, each with a `sourceRange`.
  `CSSComponentValue.tokenKind` is the kind of a preserved token, for matching a grammar without unwrapping each value.
  A stylesheet is `[CSSRule]`.
  Preludes and values are left as component values for the Selectors and Style packages to match against their grammars.
- `CSSAnPlusB`: the step and offset of an An+B, matched from component values with `CSSAnPlusB(_:)`.
- `CSSStylesheetDecoding.decode(_:protocolEncodingLabel:environmentEncoding:)`: CSS Syntax's "decode" of a stylesheet's bytes, with the fallback encoding of "determine the fallback encoding": a byte order mark, else the `Content-Type` `charset`, else a `@charset "…";` at the start (UTF-16 meaning UTF-8), else the referring document's encoding, else UTF-8.
- `CSSSerialization`: the CSSOM's "serialize an identifier" and "serialize a string", and CSS Syntax's "serialize an `<an+b>` value" and serialization of component values (section 9), for every package that writes CSS back out.

Consumed: `Encoding` from TextEncoding, for decoding, and Infra's ASCII case operations, for keyword matching.
Those are the only packages this one depends on.

## Conformance

The suite is [romainmenke/css-tokenizer-tests](https://github.com/romainmenke/css-tokenizer-tests), pinned to a commit in `script/bootstrap`, which fetches it into `Suites/css-tokenizer-tests`.
It has two folders of tests, and both are run:

- `tests`: small cases, each a folder with a `source.css` and a `tokens.json` listing the expected tokens with their types, source text, values, and source offsets.
- `tests-community`: the stylesheets of Bootstrap, Open Props, and Tailwind CSS, where `tokens.json` gives only each token's type and source text.

`script/test` runs every case.
The ratchet is `tokenizerCorpusMatchesExpectedFailures` in `Tests/CSSParserTests/TokenizerCorpusTests.swift`.
It is ConformanceRunner's: the cases known to fail are listed as `<category>/<case>`, one per line, in `Tests/ExpectedFailures/css-tokenizer-tests/<folder>.txt`, one file per upstream folder (`tests`, `tests-community`); a folder with no file has no expected failures.
A case that fails without being listed fails the test, and so does a listed case that passes.
After making more cases pass, run `CONFORMANCE_RATCHET=tighten script/test` to drop them from the lists.
Never add a case to a list by hand.
ConformanceRunner's `AGENT.md` has the other switches.

The parser suite is [css-parsing-tests](https://github.com/CourtBouillon/css-parsing-tests), also pinned in `script/bootstrap`.
It is one JSON file per parser entry point, alternating inputs and expected results.
`component_value_list.json`, `one_component_value.json`, and `An+B.json` are run: the other files describe rules and declarations as an older draft of the specification shaped them (a rule's block as unparsed component values, declarations with their surrounding whitespace), which the current draft no longer produces.
The ratchet is `ParsingTestsRatchetTests`; expected failures are case positions, one per line, in `Tests/ExpectedFailures/css-parsing-tests/<file>.json.txt`, and it tightens the same way.
The files not run are reported as skips, one per case.
The twelve expected failures in `component_value_list` are all places where the suite follows the older draft: unicode-range tokens produced everywhere, the `~=`-style match tokens, and every non-ASCII code point allowed in a name.

Both ratchets report to the repo's conformance report: one result per tokenizer folder under `css-tokenizer-tests`, and one per parser file under `css-parsing-tests`.

web-platform-tests' `css/css-syntax` and `css/css-parser-api` are counted as not run yet (`WPTNotRunYetTests`), each directory one record by WPTSubtests' `WPTDirectoryCases`, as the rows "wpt css-syntax" and "wpt css-parser-api": most of their files parse through the CSSOM, which needs a page and its scripts.

Rules and declarations are covered by hand-written fixtures, one folder of `Tests/Fixtures/` per parser entry point (`Stylesheets`, `DeclarationLists`, `Rules`, `Declarations`), as pairs of `<name>.css` and `<name>.parsed`.
`CSS_PARSER_RECORD_FIXTURES=1 script/test` records them too.

Hand-written tokenizer fixtures live in `Tests/Fixtures/Tokenizer/` as pairs of `<name>.css` and `<name>.tokens`.
They cover what the corpus does not: UTF-8 source ranges, input preprocessing, unicode ranges, and parse errors.
A `.tokens` file lists the tokens and then the parse errors.
The fixtures in `Tests/Fixtures/TokenizerUnicodeRanges/` are tokenized with unicode ranges allowed.
The fixtures in `Tests/Fixtures/TokenizerEndOfFile/` are tokenized without the final newline of the file, for input that has to end in the middle of a token.
`CSS_PARSER_RECORD_FIXTURES=1 script/test` writes the `.tokens` file of a new fixture; read it before committing it.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
