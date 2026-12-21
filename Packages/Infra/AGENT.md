# Infra

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The [WHATWG Infra Standard](https://infra.spec.whatwg.org/): the code points, bytes, strings, JSON, forgiving-base64, and namespaces that other standards refer to instead of defining again.
Each of those algorithms lives here once, so that no package implements its own copy.
Infra's data structures (lists, stacks, queues, ordered sets and maps, structs, tuples) are Swift's own types, and its conventions for writing algorithms are not code, so neither is here.
It imports nothing, not even Foundation, and depends on no other package.

## Contract

Exposed, as extensions of the standard library's types, each named after the spec's term:

- Code points, on `Unicode.Scalar`: `isASCIIWhitespace`, `isASCIITabOrNewline`, `isC0Control`, `isC0ControlOrSpace`, `isControl`, `isNoncharacter`, `isASCIIDigit`, the hex digits, the alphas, `isASCIIAlphanumeric`, and `asciiLowercased` and `asciiUppercased`.
  Surrogates are not here: a `Unicode.Scalar` cannot be one, and UTF-16 code units have `UTF16.isLeadSurrogate(_:)`.
- Strings, on `String`: `asciiLowercased()`, `asciiUppercased()`, `isASCIICaseInsensitiveMatch(_:)`, `strippingLeadingAndTrailingASCIIWhitespace()`, `strippingAndCollapsingASCIIWhitespace()`, `splitOnASCIIWhitespace()`, `splitOnCommas()`, `strippingNewlines()`, `normalizingNewlines()`, `strictlySplit(on:)`, `isCodeUnitLessThan(_:)`, and `isIdentical(to:)` ("is", the same code points, which Swift's `==` is not).
  `isCodeUnitPrefix(of:)` and `isCodeUnitSuffix(of:)` are "code unit prefix" and "code unit suffix", the spec's "starts with" and "ends with" with the arguments swapped; use them, not `hasPrefix(_:)` and `hasSuffix(_:)`, which compare by canonical equivalence.
  `codeUnitSubstring(from:length:)`, `codeUnitSubstring(from:to:)`, and `codeUnitSubstring(from:)` count UTF-16 code units, and leave U+FFFD for half of a split surrogate pair; `codePointSubstring` has the same three forms and counts code points.
  The ASCII case operations, `isIdentical(to:)`, and the code unit prefix and suffix work on UTF-8 bytes and are `@inlinable`, since selector matching and the cascade call them in hot loops.
  `isASCIIString` and `isIsomorphicString` are the "ASCII string" and "isomorphic string" predicates.
  `asciiEncoded()` is "ASCII encode", and its inverse "ASCII decode" is `asciiDecoded()` on sequences of `UInt8`.
  "Scalar value string" and "convert" are on `Collection<UInt16>`, where lone surrogates live: `isScalarValueString`, and `convertedToScalarValueString()`, which returns a `String` with U+FFFD for each lone surrogate; on a `String` the first would always be true and the second the identity.
- Position variables, on `String.UnicodeScalarView`: `collect(from:while:)` and `skipASCIIWhitespace(from:)`.
- Bytes, on sequences of `UInt8`: `isomorphicDecoded()`, `byteLowercased()`, `byteUppercased()`, `isByteCaseInsensitiveMatch(_:)`, and `isByteLessThan(_:)`, and one byte's `byteLowercased` and `byteUppercased` on `UInt8`; and `String.isomorphicEncoded()`.
- `ForgivingBase64.decode(_:)`: "forgiving-base64 decode", the bytes a string encodes, or nil for failure.
- `ForgivingBase64.encode(_:)`: "forgiving-base64 encode", bytes as base64 with padding.
- Namespaces, as static members of `String`: `htmlNamespace`, `mathMLNamespace`, `svgNamespace`, `xlinkNamespace`, `xmlNamespace`, and `xmlnsNamespace`.
- JSON, on `InfraValue`, an enum of `boolean`, `list`, `null`, `number`, `orderedMap`, and `string`, whose `InfraValue.OrderedMap` keeps its `entries` in order and matches keys by code point: `parseJSONString(_:)` ("parse a JSON string to an Infra value", nil for failure), and `serializeToJSONString(numberToString:)` and `serializeToJSONBytes(numberToString:)`, which take JSNumerics' `numberToString` for finite numbers.
  Maps come out of both with array-index keys first, as a JavaScript object's properties do.
  For JSON bytes, decode with TextEncoding's `Encoding.utf8Decode(_:)` and parse the string; the JavaScript-value algorithms are each engine's own `JSON.parse` and `JSON.stringify`.
- The JSON text grammar, for an engine's `JSON.parse` to build its own values with no `InfraValue` between: a type conforming to `JSONValueBuilder` (which may be noncopyable) calls `parseJSONText(_:maximumDepth:)` on UTF-16 code units.
  The builder makes each primitive from its source range (strings as code units, lone surrogates kept), and begins, fills, and ends each list and map; `endList(_:)` may throw a `JSONBuildFailure`.
  A text that is not JSON throws a `JSONTextFailure`, with a message and the code unit position.
- QuoteJSONString, on `Collection<UInt16>`: `quotedJSONString()`, which escapes lone surrogates as `\uXXXX`.

A package that imports Infra deletes its own copies of these, so that a name never means two things in one file.

Consumed: nothing.
Its tests use JSNumerics, for the serializer's `numberToString`, and ConformanceRunner, for the JSON suites' ratchets.

## Conformance

Infra has no conformance suite of its own: web-platform-tests' `infra` folder tests the harness, not this standard.
Its algorithms are tested here against data files in `Tests/Fixtures/infra/`, one per algorithm, in the shape web-platform-tests uses for shared data (`fetch/data-urls/resources/base64.json`), so that they can be proposed upstream.
Upstream, they are measured through the suites of the standards that use them.
Each data file is a home-grown row, `Infra (home-grown)` (`HomeGrownRow`), checked under the ratchet with its cases named by operation and place in the list; a file that maps operations to cases needs a check for every operation it has.
Every row reports under the Infra area.

The JSON parser and serializer are also measured against two JSON suites, which `script/bootstrap` fetches from the project's forks:

- JSONTestSuite's `test_parsing` (`y_` files must parse, `n_` files must fail, and an `i_` file is skipped with what the parser did as the reason) and `test_transform` (every file must parse), reported as the row `JSONTestSuite Infra`, apart from JSInterpreter's `JSONTestSuite` row for its `JSON.parse`.
- nativejson-benchmark's `data/jsonchecker` (`pass` files must parse, `fail` files must fail, the two upstream marks `_EXCLUDE` skipped) and `data/roundtrip` (parse, then serialize, gives the text back), reported as the row `nativejson-benchmark`.

Each file is read as bytes and UTF-8 decoded first (see Decisions).
The roundtrip files whose numbers Number::toString writes differently are support decisions, not failures.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
