# WebSecurity

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The web's security policies as data and algorithms, for Fetch and the document layer to call: Content Security Policy Level 3, Mixed Content and Secure Contexts, HSTS (RFC 6797), and Permissions Policy, with Structured Field Values for HTTP (RFC 9651), which Permissions Policy is written in. This is component P5 in `project/PLAN.md`.

Not here: fetching, sending violation reports (they are data here), documents, and anything that decides what a page sees in JavaScript.

## Contract

Exposed, all `Sendable` value types:

- `StructuredField`: RFC 9651's types, `BareItem` (`integer`, `decimal` as an exact `Decimal`, `string`, `token`, `byteSequence`, `boolean`, `date`, `displayString`), `Item`, `Parameters` and `Parameter`, `InnerList`, `Member`, `List`, `Dictionary` and `DictionaryMember`. `List(parsing:)`, `Dictionary(parsing:)`, and `Item(parsing:)` parse a field value (several field lines joined by `", "`) and return nil on failure; `serialized` serializes, nil when a value cannot be.

Consumed: Foundation.

## Conformance

Run `script/bootstrap` once, then `script/test`.

- [httpwg/structured-field-tests](https://github.com/httpwg/structured-field-tests) at `d2631437ac370a3a231be9f1d71aa8bfbf91a007` (BSD 3-clause, IETF Trust), read as data. Every file at the root is parsed, and what parses is compared with `expected` and serialized back to `canonical` (or `raw`); `serialisation-tests/` is serialized. All 2,162 cases pass.

The ratchet: `Tests/ExpectedFailures/` mirrors upstream paths, one text file per upstream file, one failing case per line. `WEBSECURITY_UPDATE_EXPECTED_FAILURES=1 script/test` rewrites the lists; check that the diff only removes lines. Results are reported as "structured-field-tests".

## Decisions

Newest first. What was chosen, what was rejected, and why.

- Structured field decimals are Foundation's `Decimal`, not `Double`: the RFC's decimals are exact (12 integer and 3 fractional digits), and serialization rounds ties to even on the decimal digits (`0.5015` is `0.502`), which a binary double gets wrong. The test harness reads a JSON decimal as its shortest round-trip digits, as the suite's README says.
- Structured field parsing is written here from RFC 9651 section 4.2, with serialization (4.1) so the corpus's `canonical` forms check what was parsed. No parser existed in the repo, and Foundation has no public one. Base64 is written here too: the RFC asks parsers to accept missing padding and non-zero pad bits, which `Data(base64Encoded:)` does not promise.
- The structured-field-tests suite is pinned to `d2631437ac370a3a231be9f1d71aa8bfbf91a007`, the head of `main` on 2026-12-03, and fetched by `script/bootstrap`, never committed.
- Package and module name `WebSecurity`. Rejected: `Security`, which collides with Apple's `Security.framework` module in any file that imports both, as the plan's "Security" component name would.
