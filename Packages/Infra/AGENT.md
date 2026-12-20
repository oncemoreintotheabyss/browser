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
- Strings, on `String`: `asciiLowercased()`, `asciiUppercased()`, `isASCIICaseInsensitiveMatch(_:)`, `strippingLeadingAndTrailingASCIIWhitespace()`, `strippingAndCollapsingASCIIWhitespace()`, `splitOnASCIIWhitespace()`, `splitOnCommas()`, `strippingNewlines()`, `normalizingNewlines()`, `isCodeUnitLessThan(_:)`, and `isIdentical(to:)` ("is", the same code points, which Swift's `==` is not).
  The ASCII case operations and `isIdentical(to:)` work on UTF-8 bytes and are `@inlinable`, since selector matching and the cascade call them in hot loops.
- Position variables, on `String.UnicodeScalarView`: `collect(from:while:)` and `skipASCIIWhitespace(from:)`.
- Bytes, on sequences of `UInt8`: `isomorphicDecoded()`, `byteLowercased()`, `byteUppercased()`, and `isByteCaseInsensitiveMatch(_:)`, and one byte's `byteLowercased` and `byteUppercased` on `UInt8`; and `String.isomorphicEncoded()`.
- `ForgivingBase64.decode(_:)`: "forgiving-base64 decode", the bytes a string encodes, or nil for failure.
- `ForgivingBase64.encode(_:)`: "forgiving-base64 encode", bytes as base64 with padding.
- Namespaces, on `Namespace`, as `String`s: `html`, `mathML`, `svg`, `xlink`, `xml`, and `xmlns`, the spec's HTML, MathML, SVG, XLink, XML, and XMLNS namespaces.

A package that imports Infra deletes its own copies of these, so that a name never means two things in one file.

Consumed: nothing.

## Conformance

Infra has no conformance suite of its own: web-platform-tests' `infra` folder tests the harness, not this standard.
Its algorithms are tested here against data files in `Tests/Fixtures/`, one per algorithm, in the shape web-platform-tests uses for shared data (`fetch/data-urls/resources/base64.json`), so that they can be proposed upstream.
Upstream, they are measured through the suites of the standards that use them.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
