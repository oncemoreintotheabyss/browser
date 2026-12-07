# CSSParser

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

This package implements [CSS Syntax Module Level 3](https://drafts.csswg.org/css-syntax-3/): turning the text of a stylesheet into tokens, and tokens into rules, declarations, and component values.
It takes text that is already decoded; `CSSStylesheetDecoding` decodes a fetched stylesheet's bytes first (section 3.2), with TextEncoding.
It does not know what any property, selector, or at-rule means: that belongs to the packages that build on its output (Selectors, Style).

## Contract

Exposed, all `Sendable` plain data:

- `CSSToken`: a token's `kind` and its `sourceRange`, the UTF-8 offsets into the original text.
- `CSSToken.Kind`: one case per token type of the specification, with the values the specification gives that type.
- `CSSNumericValue`: the value, integer flag, and sign character of a number, percentage, or dimension.
- `CSSParseError`: the kind and UTF-8 offset of a parse error. `CSSTokenizer.parseErrors` lists the ones met so far.
- `CSSTokenizer`: created with a `String`; `nextToken(unicodeRangesAllowed:)` is the specification's "consume a token" with its "unicode ranges allowed" flag, and `remainingTokens()` is every token up to the end of the input.

- `CSSSyntaxParser`: created with a `String`; its `parse...` methods are the specification's parser entry points, and `parseErrors` lists the tokenizer's and the parser's errors.
- `CSSRule`, `CSSAtRule`, `CSSQualifiedRule`, `CSSDeclaration`, `CSSComponentValue`, `CSSFunction`, `CSSSimpleBlock`: what the parser produces, each with a `sourceRange`. `CSSComponentValue.tokenKind` is the kind of a preserved token, for matching a grammar without unwrapping each value. A stylesheet is `[CSSRule]`. Preludes and values are left as component values for the Selectors and Style packages to match against their grammars.
- `CSSAnPlusB`: the step and offset of an An+B, matched from component values with `CSSAnPlusB(_:)`.
- `CSSStylesheetDecoding.decode(_:protocolEncodingLabel:environmentEncoding:)`: CSS Syntax's "decode" of a stylesheet's bytes, with the fallback encoding of "determine the fallback encoding": a byte order mark, else the `Content-Type` `charset`, else a `@charset "…";` at the start (UTF-16 meaning UTF-8), else the referring document's encoding, else UTF-8.
- `CSSSerialization`: the CSSOM's "serialize an identifier" and "serialize a string", and CSS Syntax's "serialize an `<an+b>` value", for every package that writes CSS back out.

Consumed: `Encoding` from TextEncoding, for decoding. It is the only package this one depends on.

## Conformance

The suite is [romainmenke/css-tokenizer-tests](https://github.com/romainmenke/css-tokenizer-tests), pinned to a commit in `script/bootstrap`, which fetches it into `Suites/css-tokenizer-tests`.
It has two folders of tests, and both are run:

- `tests`: small cases, each a folder with a `source.css` and a `tokens.json` listing the expected tokens with their types, source text, values, and source offsets.
- `tests-community`: the stylesheets of Bootstrap, Open Props, and Tailwind CSS, where `tokens.json` gives only each token's type and source text.

`script/test` runs every case.
The ratchet is `tokenizerCorpusMatchesExpectedFailures` in `Tests/CSSParserTests/TokenizerCorpusTests.swift`.
The cases known to fail are listed by name, one per line, in `Tests/ExpectedFailures/css-tokenizer-tests/<category>.txt`, one file per upstream category folder; a category with no file has no expected failures.
A case that fails without being listed fails the test, and so does a listed case that passes.
After making more cases pass, run `CSS_PARSER_TIGHTEN_RATCHET=1 script/test` to drop them from the lists. Never add a case to a list by hand.

The test prints the pass count of each folder as `css-tokenizer-tests/<folder>: <passing> / <total> passing`.

The parser suite is [css-parsing-tests](https://github.com/CourtBouillon/css-parsing-tests), also pinned in `script/bootstrap`.
It is one JSON file per parser entry point, alternating inputs and expected results.
`component_value_list.json`, `one_component_value.json`, and `An+B.json` are run: the other files describe rules and declarations as an older draft of the specification shaped them (a rule's block as unparsed component values, declarations with their surrounding whitespace), which the current draft no longer produces.
The ratchet is `ParsingTestsRatchetTests`; expected failures are case positions, one per line, in `Tests/ExpectedFailures/css-parsing-tests/<file>.txt`, and it tightens the same way.
The twelve expected failures in `component_value_list` are all places where the suite follows the older draft: unicode-range tokens produced everywhere, the `~=`-style match tokens, and every non-ASCII code point allowed in a name.

Both ratchets write their counts to `.build/conformance/` with `ConformanceResult.swift` (a copy of the repo's template) for the repo's conformance report: one result per tokenizer folder under `css-tokenizer-tests`, and one per parser file under `css-parsing-tests`.

Rules and declarations are covered by hand-written fixtures, one folder of `Tests/Fixtures/` per parser entry point (`Stylesheets`, `DeclarationLists`, `Rules`, `Declarations`), as pairs of `<name>.css` and `<name>.parsed`. `CSS_PARSER_RECORD_FIXTURES=1 script/test` records them too.

Hand-written tokenizer fixtures live in `Tests/Fixtures/Tokenizer/` as pairs of `<name>.css` and `<name>.tokens`.
They cover what the corpus does not: UTF-8 source ranges, input preprocessing, unicode ranges, and parse errors.
A `.tokens` file lists the tokens and then the parse errors.
The fixtures in `Tests/Fixtures/TokenizerUnicodeRanges/` are tokenized with unicode ranges allowed.
The fixtures in `Tests/Fixtures/TokenizerEndOfFile/` are tokenized without the final newline of the file, for input that has to end in the middle of a token.
`CSS_PARSER_RECORD_FIXTURES=1 script/test` writes the `.tokens` file of a new fixture; read it before committing it.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **Decoding a stylesheet's bytes lives here, on TextEncoding.** Section 3.2 is CSS Syntax's own algorithm, and both the Swift engine (over Fetch) and RenderPage (from files) need it. Rejected: a copy in each loader, and Style, whose loader protocol already takes decoded text. A `@charset` rule must use double quotes and end within the first 1024 bytes, byte for byte, as the specification says.

- **An+B clamps A and B to the range of a 32-bit signed integer.** CSS Values Level 4, section 4, says a value the implementation cannot represent is clamped to the closest one it can, not rejected; wpt's `css/selectors/nth-child-large-anplusb-clamp.html` expects `:nth-child(99999999999999999999)` to serialize as `:nth-child(2147483647)`, which is the range browsers keep. Rejected: clamping to Swift's `Int`, which is spec-conforming but serializes differently from every browser and from wpt; and rejecting the value, as before, which drops the whole selector.

- **Selectors did not need the parser to take component values, so it still takes text only.** The Selectors package was the first caller that starts from component values (a qualified rule's prelude, the arguments of `:is()`). It matches its grammar against them directly, as `CSSAnPlusB(_:)` does, and wanted two things: `CSSComponentValue.tokenKind` and `isWhitespace` made public, and identifier and string serialization. None of the parser's entry points is useful to it on component values: "parse a comma-separated list of component values" drops the empty group after a trailing comma, which a selector list must reject, so Selectors splits at commas itself. Add component value input when a caller needs rules or declarations out of component values, which CSS Nesting and Style may.

- **Identifier and string serialization live here, as `CSSSerialization`.** The CSSOM defines them, not CSS Syntax, but they are the tokenizer's rules for names and strings run backwards, and Selectors and Style both need them to serialize what they parsed. Rejected: a copy in each of those packages, and a CSSOM package of its own for two functions.

- **An+B lives here, with `step` and `offset` for the specification's A and B.** The notation is defined by CSS Syntax, section 6, in terms of tokens, and css-parsing-tests has a file for it, so it belongs next to the tokenizer rather than in Selectors. `CSSAnPlusB(_:)` matches a whole list of component values; a caller with `2n+1 of .item` passes the part before the `of`. Rejected: single-letter property names, which the lint rules and the style guide both refuse.

- **Parser fixtures show component values by their source text.** A `.parsed` file has one line per rule or declaration, and each prelude or value item is written as what it is and the text it covers. That shows where the parser drew every line; the tokens inside are the tokenizer fixtures' business. Rejected: dumping every token of every value, which buries the structure.
- **The value of a `unicode-range` declaration is tokenized again from the value's own text.** The specification re-tokenizes the text of everything "consume a list of component values" returned, which still includes the `!important`, so read literally the `!important` would end up back in the value. We re-tokenize only the value, after the important flag is taken out.
- **"Consume a block's contents" appends the waiting declarations before it returns.** The current draft says "return rules" at the `}` or the end of the input without appending the declarations collected since the last rule, which read literally loses the declarations of every style rule. This is taken to be an omission in the draft.
- **A list of declarations inside a block is `CSSRule.nestedDeclarations`.** The specification's "consume a block's contents" returns rules mixed with lists of declarations. A qualified rule takes the first list as its `declarations` and keeps later ones among its `childRules`, as the specification says. An at-rule keeps them all in `childRules`, because the specification leaves their meaning to each at-rule. Rejected: a separate block-item enum, which would be a second type for the same two cases.
- **A stylesheet is `[CSSRule]`.** The specification's stylesheet has a list of rules and a location; the location belongs to whoever fetched it. Rejected: a `CSSStyleSheet` type here, a name the CSSOM will want.
- **Only something that starts with an identifier is tried as a declaration inside a block.** The specification tries everything as a declaration first and falls back to a rule. Anything else fails the first step of "consume a declaration", so going straight to the rule gives the same result without parsing it twice.

- **css-parsing-tests is the parser's suite, for component values only.** It is the suite tinycss2 and Servo's cssparser use, and it is plain JSON. Its rule and declaration files follow the 2021 draft, so they are not run; hand-written fixtures cover rules and declarations. Rejected: converting our results back into the 2021 shapes to run those files, which would test the conversion more than the parser.
- **Blocks and functions nest at most 128 deep.** The parser is recursive, and CSS from the network must not be able to overflow the stack. Past the limit the contents of the block or function are skipped without recursion, it comes out empty, and a `nestingTooDeep` parse error is recorded. Rejected: an explicit stack throughout, which makes every algorithm harder to compare with the specification for input nobody writes.
- **The parser treats every well-formed construct as valid in the current context.** The specification leaves validity to whoever knows the properties, selectors, and at-rules. So the parser keeps unknown declarations and rules, and the Style and Selectors packages drop what they do not recognize. The grouping of declarations and rules comes out the same either way.
- **The parser takes text, not a list of tokens.** The specification's entry points also accept token lists. Nothing needs that yet: a consumer that already has component values matches them against its own grammar. Add it when a caller needs it.
- **The token stream tokenizes in lockstep with parsing and is a value.** It holds the tokenizer and one token of lookahead, so there is no token array for a whole stylesheet. The specification's mark and restore are a copy and an assignment.
- **The parser type is `CSSSyntaxParser`.** A type named `CSSParser` would have the module's name, which makes qualified names ambiguous. Its entry points are mutating methods rather than free functions so that the parse errors stay available on the value afterwards.

- **Names, strings, whitespace, comments, and digits are read as runs of bytes where that is safe.** `CSSInputStream.consumeBytes(while:)` skips a run that needs no decoding and no preprocessing, and the value is the source text of the run; anything else (an escape, a non-ASCII code point in a name, CR, FF, U+0000) falls back to the code point loop that follows the specification step by step. On an Apple Silicon laptop, a release build went from about 55 MB/s to about 95 MB/s on the 3.6 MB Tailwind stylesheet of the corpus. Rejected for now: interning names and avoiding a `String` per token, which would change the token type; revisit if profiles of the whole engine show the tokenizer.

- **The corpus's `tests-community` folder is part of the ratchet.** It is four whole stylesheets, about 4 MB of CSS, and checks only token types and source text, which is what real-world input is good for. It adds a few seconds to the test run, most of it decoding 50 MB of JSON.

- **Fixtures that must end mid-token live in their own folder and are tokenized without their final newline.** Every file in the repo ends with a newline, but a string, URL, or escape cut off by the end of the input cannot be followed by one. Rejected: fixture files without a final newline, and inline strings in the tests.
- **Parse errors are recorded, not thrown.** The specification never stops at a parse error, so the tokenizer appends a `CSSParseError` (kind and offset) to `parseErrors` and carries on. Only the places where the specification says "this is a parse error" record one; a bad-url token caused by whitespace inside the URL is not called an error by the tokenizer section, so it records none. Rejected: a callback or delegate, which would make the tokenizer no longer plain `Sendable` data.

- **Unicode ranges follow the current draft: a flag on "consume a token", off by default.** `nextToken(unicodeRangesAllowed: true)` produces a unicode-range token where the text allows one; otherwise `U+26` is an identifier and a number. The parser will set the flag only while consuming the value of a `unicode-range` descriptor. Rejected: always producing the token as older drafts did (it breaks selectors such as `u+a`), and re-parsing the range out of ordinary tokens as the 2019 draft did (the current draft dropped it). The corpus has no unicode-range cases, so hand-written fixtures cover it.

- **A `url(` function token never includes the whitespace after it.** For `url(  "x")` the specification's "consume an ident-like token" consumes all but one of the whitespace code points into the function token. We leave them all for the whitespace token that follows. The sequence of token kinds is identical; only the source ranges differ, and a function token whose range is exactly `url(` is what a consumer slicing the source expects. The corpus expects this too. Rejected: following the wording to the letter and keeping two corpus cases as permanent expected failures.

- **A number's value is parsed from its whole representation by `Double.init(_: String)`.** The specification multiplies the number part by ten to the power of the exponent part, which is exact only in real arithmetic. Parsing the text in one step gives the correctly rounded `Double`, the same value JavaScript engines give. A number too large for a `Double` is infinite and one too small is zero; clamping is left to whoever uses the value. Rejected: doing the multiplication in floating point, which is off by a unit in the last place for some inputs.

- **Fixtures are golden files, recorded then reviewed.** A `.tokens` file is one line per token: the source range and Swift's own description of the kind. Rejected: a hand-written token formatter, because a `switch` over every token kind is more code to keep right than the output is worth.
- **Expected failures are one file per upstream category folder, not per test case.** Upstream a test case is a folder of two files, and a file that could only ever hold one name would be noise. A category file listing case names keeps concurrent edits apart just as well.
- **The corpus's `comment` entries are ignored.** The specification's tokenizer consumes comments without producing a token, so `CSSTokenizer` has no comment token. Rejected: adding a comment token to match the corpus, because every consumer would have to skip it. A comment still shows as a gap between source ranges.
- **The end of the input is `nil`, and code points are `Unicode.Scalar`.** This lets the tokenizer be written with literals (`input.peek() == "/"`) and read like the specification. Rejected: `UInt32` with a sentinel value, which is no faster in practice and needs a named constant for every code point.
- **Input preprocessing happens while reading, not as a pass over the text.** `CSSInputStream` reads UTF-8 bytes and filters each code point as it decodes it. Rejected: building a preprocessed copy of the text first, because offsets into the copy would no longer be offsets into the original, and it doubles the memory for a stylesheet.
- **Source positions are UTF-8 offsets into the original text.** UTF-8 is `String`'s native storage, so slicing the source by a token's range is cheap, and line and column can be derived from an offset when someone needs them. Rejected: UTF-16 offsets (what the corpus uses; the test harness converts), `String.Index` (not plain data, and tied to one string instance), and line and column pairs on every token (cost on the hot path for something only error reporting wants).
- **Tokens do not carry their source text.** The range is enough to slice it back out, and most consumers never need it.
- **`CSSToken.Kind` is an enum with associated values, named after the specification's token types with abbreviations spelled out** (`identifier` for `<ident-token>`, `delimiter` for `<delim-token>`). `cdo` and `cdc` are initialisms and stay as they are.
- **The conformance suite is romainmenke/css-tokenizer-tests.** It is a maintained corpus of CSS sources with the expected tokens as JSON, so it can be read from Swift directly. Rejected: the `css/css-syntax` folder of web-platform-tests, because those tests are HTML pages driven by `testharness.js` that observe the tokenizer through the CSSOM, so they need a JavaScript engine and a DOM. They become usable once the engine can run WPT. Rejected: writing our own corpus only, because an independent one finds the mistakes we would repeat in our own.
