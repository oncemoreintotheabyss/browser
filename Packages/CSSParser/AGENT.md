# CSSParser

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

This package implements [CSS Syntax Module Level 3](https://drafts.csswg.org/css-syntax-3/): turning the text of a stylesheet into tokens, and tokens into rules, declarations, and component values.
It takes text that is already decoded; finding a stylesheet's encoding and decoding its bytes is not done here.
It does not know what any property, selector, or at-rule means: that belongs to the packages that build on its output (Selectors, Style).

## Contract

Exposed, all `Sendable` plain data:

- `CSSToken`: a token's `kind` and its `sourceRange`, the UTF-8 offsets into the original text.
- `CSSToken.Kind`: one case per token type of the specification, with the values the specification gives that type.
- `CSSNumericValue`: the value, integer flag, and sign character of a number, percentage, or dimension.
- `CSSParseError`: the kind and UTF-8 offset of a parse error. `CSSTokenizer.parseErrors` lists the ones met so far.
- `CSSTokenizer`: created with a `String`; `nextToken(unicodeRangesAllowed:)` is the specification's "consume a token" with its "unicode ranges allowed" flag, and `remainingTokens()` is every token up to the end of the input.

Consumed: nothing. This package depends on no other package.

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

Hand-written fixtures live in `Tests/Fixtures/Tokenizer/` as pairs of `<name>.css` and `<name>.tokens`.
They cover what the corpus does not: UTF-8 source ranges, input preprocessing, unicode ranges, and parse errors.
A `.tokens` file lists the tokens and then the parse errors.
The fixtures in `Tests/Fixtures/TokenizerUnicodeRanges/` are tokenized with unicode ranges allowed.
The fixtures in `Tests/Fixtures/TokenizerEndOfFile/` are tokenized without the final newline of the file, for input that has to end in the middle of a token.
`CSS_PARSER_RECORD_FIXTURES=1 script/test` writes the `.tokens` file of a new fixture; read it before committing it.

## Decisions

Newest first. What was chosen, what was rejected, and why.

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
