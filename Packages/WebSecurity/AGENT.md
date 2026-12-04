# WebSecurity

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The web's security policies as data and algorithms, for Fetch and the document layer to call: Content Security Policy Level 3, Mixed Content and Secure Contexts, HSTS (RFC 6797), and Permissions Policy, with Structured Field Values for HTTP (RFC 9651), which Permissions Policy is written in. This is component P5 in `project/PLAN.md`.

Not here: fetching, sending violation reports (they are data here), documents, and anything that decides what a page sees in JavaScript.

## Contract

Exposed, all `Sendable` value types:

- `StructuredField`: RFC 9651's types, `BareItem` (`integer`, `decimal` as an exact `Decimal`, `string`, `token`, `byteSequence`, `boolean`, `date`, `displayString`), `Item`, `Parameters` and `Parameter`, `InnerList`, `Member`, `List`, `Dictionary` and `DictionaryMember`. `List(parsing:)`, `Dictionary(parsing:)`, and `Item(parsing:)` parse a field value (several field lines joined by `", "`) and return nil on failure; `serialized` serializes, nil when a value cannot be.

Content Security Policy Level 3 ([spec](https://w3c.github.io/webappsec-csp/), read at `w3c/webappsec-csp@e3461f7`; section numbers are the rendered spec's):

- `ContentSecurityPolicy` (a policy: `directives`, `disposition` `.enforce` or `.report`, `source` `.header` or `.meta`, `serialized`), `init(parsing:source:disposition:)` (2.2.1), `policies(parsingHeaderValues:disposition:)` (one field's values split on commas), and `init?(parsingMetaContent:)` (HTML's `<meta>` processing, which drops `report-uri`, `frame-ancestors`, and `sandbox`).
- `CSPDirective` (`name`, `value`, `sourceList`), `CSPSourceExpression` (`wildcard`, `scheme`, `host` with `CSPHostSource`, `keyword` with `CSPKeyword`, `nonce`, `hash` with `CSPHashAlgorithm`).
- `CSPList` (`policies`, `selfOrigin`), `init(contentSecurityPolicy:contentSecurityPolicyReportOnly:responseURL:)` (2.2.2), and its checks, each returning a `CSPCheckResult` (`isBlocked`, `violations`): `shouldBlock(_:)` (4.1.2), `reportViolations(for:)` (4.1.1), `shouldBlock(responseAt:to:)` (4.1.3), `shouldBlockInline(_:type:source:)` (4.2.3), `shouldBlockNavigation(_:isFormSubmission:)` (4.2.4), `shouldBlockNavigationResponse(at:ancestorOrigins:)` (`frame-ancestors`, 6.4.2.1), `shouldBlockBase(_:)` (6.3.1.1), `shouldBlockStringCompilation(source:)` (4.4.1), `shouldBlockWasmCompilation()` (4.5.1), and `shouldBlockRTCConnection` (4.3.1).
- `CSPRequest` (what CSP reads from a Fetch request: `url`, `currentURL`, `destination`, `initiator`, `nonce`, `integrityMetadata`, `parserMetadata`, `redirectCount`), `RequestDestination`, `RequestInitiator`, and `ParserMetadata`, whose raw values are Fetch's.
- `CSPInlineElement` (what an inline check reads from an element: `isScript`, `attributes`, `nonce`, `hadDuplicateAttribute`, `isParserInserted`, `isNonceable`) and `CSPInlineType`.
- `CSPEffectiveDirective`: `forRequest(destination:initiator:)`, `forInline(_:)`, `fallbackList(_:)`, `shouldExecute(_:_:in:)` (6.8).
- `CSPViolation` (`policy`, `effectiveDirective`, `resource`, `sample`, and the fields only the caller knows: `url`, `referrer`, `status`, `sourceFile`, `lineNumber`, `columnNumber`; `reportURIEndpoints`, `reportToGroup`) and `CSPViolationReport` (the event's and report body's fields, `stripped(_:)`, `deprecatedSerialization` for `report-uri`).

Consumed: `WebURL` (URLs and origins, which Fetch also passes around), Foundation, and CryptoKit (hash sources).

## Integration

What Fetch and the document layer must call, and where. WebSecurity never calls them.

### Fetch

Build a `CSPRequest` from the request (`RequestDestination(rawValue: request.destination.rawValue)`, likewise the initiator) and keep the client's `CSPList` on the request (the standard's policy container's CSP list).

Step numbers are main fetch's in `whatwg/fetch` as read on 2026-12-04; the step names are what to look for if they move.

- Step 4, "report Content Security Policy violations for request": `cspList.reportViolations(for:)`, and send each violation's reports.
- Step 7, "should request be blocked by Content Security Policy", on every request and redirect: `cspList.shouldBlock(_:)`; a network error when `isBlocked`.
- Step 20, "should internalResponse to request be blocked by Content Security Policy": `cspList.shouldBlock(responseAt: internalResponse.url, to:)`; a network error when `isBlocked`.
- A document response's own list: `CSPList(contentSecurityPolicy:contentSecurityPolicyReportOnly:responseURL:)` from the response's `Content-Security-Policy` and `Content-Security-Policy-Report-Only` values (`headerList.getDecodeAndSplit` is not needed: pass each field line; commas are split here).

### Document layer

The document owns its `CSPList` (the policy container's), adds `<meta>` policies to it with `ContentSecurityPolicy(parsingMetaContent:)`, fills in each violation's `url`, `referrer`, `status`, and source position, fires `securitypolicyviolation` from `CSPViolationReport`, and queues reports.

- Navigation: `shouldBlockNavigation(_:isFormSubmission:)` on the initiator's list before fetching; `shouldBlockNavigationResponse(at:ancestorOrigins:)` on the response's list before creating the document.
- `<script>`, `<style>`, event handler attributes, and `style` attributes: `shouldBlockInline(_:type:source:)`.
- `<base href>`: `shouldBlockBase(_:)`. `eval` and `Function`: `shouldBlockStringCompilation(source:)`. WebAssembly compilation: `shouldBlockWasmCompilation()`.

## Seams

- The script directives' "potentially report hash" (`'report-sha256'` and friends) needs the response body and the Reporting API: not done.
- Trusted Types (`'trusted-types-eval'`, `require-trusted-types-for`, `trusted-types`) is not done; string compilation is checked without it.
- `connect-src` for WebTransport with a hash list (`'unsafe-webtransport-hashes'`) is not done: `CSPRequest` has no mode.
- `sandbox` is parsed and kept; turning it into HTML's sandboxing flags and the worker initialization check are the document layer's.

## Conformance

Run `script/bootstrap` once, then `script/test`.

- [httpwg/structured-field-tests](https://github.com/httpwg/structured-field-tests) at `d2631437ac370a3a231be9f1d71aa8bfbf91a007` (BSD 3-clause, IETF Trust), read as data. Every file at the root is parsed, and what parses is compared with `expected` and serialized back to `canonical` (or `raw`); `serialisation-tests/` is serialized. All 2,162 cases pass.
- web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`, the commit the other packages pin, fetched for `content-security-policy`, `mixed-content`, `permissions-policy`, and `secure-contexts`. Their tests are scripted pages, so the data-shaped cases are ported by hand to `Tests/Fixtures/`, each citing its upstream file, with wptserve's substitutions written out. The fixtures follow.
- `content-security-policy/requests.json`: 103 of 103 request checks (`generic/only-valid-whitespaces-are-allowed.html`, `generic/invalid-characters-in-policy.html`, `generic/case-insensitive-scheme.sub.html`, `generic/source-list-wildcard-host-and-port.https.sub.html`, `generic/src-trailing-dot.sub.any.js`, `parsing/invalid-bytes.html`, `parsing/invalid-directive.html`, `img-src/`, `script-src/script-src-strict_dynamic_discard_source_expressions.html`, `script-src/script-src-sri_hash.sub.html`, `worker-src/dedicated-*`), each delivered by `<meta>`, by header, or both, as upstream does.
- `content-security-policy/inline.json`: 26 of 26 inline checks (`unsafe-hashes/`, `script-src/non-nonceable-elements.html`, `script-src/nonce-with-trailing-characters-blocked.html`, `parsing/keyword-source-with-trailing-characters.html`).

The ratchet: `Tests/ExpectedFailures/` mirrors upstream paths, one text file per upstream file, one failing case per line. `WEBSECURITY_UPDATE_EXPECTED_FAILURES=1 script/test` rewrites the lists; check that the diff only removes lines. Results are reported as "structured-field-tests".

## Decisions

Newest first. What was chosen, what was rejected, and why.

- CSP checks return violations as data (`CSPCheckResult`) instead of reporting them: this package has no global object, event loop, or network. The violation's global-dependent fields (`url`, `referrer`, `status`, source position) are filled in by the caller, which has them.
- Ported web-platform-tests cases live in JSON fixtures under the ratchet with the name `nil` (not in the repo's conformance report, which counts upstream files read as they are). Rejected: reporting them as "wpt content-security-policy" numbers, which would compare hand-picked cases with whole upstream files.
- A CSP directive whose name or value holds an ASCII control character other than whitespace is ignored, beyond the spec's parse algorithm (which would keep it and match nothing, blocking everything). The directive grammar forbids such characters, browsers drop the directive, and `parsing/invalid-bytes.html` and `generic/only-valid-whitespaces-are-allowed.html` (U+000B) expect it.
- Origins are `WebURL.Origin`, and the package depends on `WebURL`. An opaque origin is never the same as another, so `'self'` in an opaque-origin document matches nothing and an opaque `frame-ancestors` ancestor matches nothing (its serialization `null` is not a URL). Rejected: a protocol over URLs, which would only re-describe `WebURL` for no second implementation; Fetch already passes `WebURL`s.
- Request-shaped inputs (`CSPRequest`, `RequestDestination`, `RequestInitiator`, `ParserMetadata`) are this package's own types with Fetch's raw values, so Fetch depends on this package and not the other way around.
- `CSPDirective` parses its value into `sourceList` once, when it is made. Tokens that are not source expressions are dropped from `sourceList` (they match nothing) but kept in `value` for serialization. `'none'` is a keyword that matches nothing, which is what the spec's `'none'` special case amounts to.

- Structured field decimals are Foundation's `Decimal`, not `Double`: the RFC's decimals are exact (12 integer and 3 fractional digits), and serialization rounds ties to even on the decimal digits (`0.5015` is `0.502`), which a binary double gets wrong. The test harness reads a JSON decimal as its shortest round-trip digits, as the suite's README says.
- Structured field parsing is written here from RFC 9651 section 4.2, with serialization (4.1) so the corpus's `canonical` forms check what was parsed. No parser existed in the repo, and Foundation has no public one. Base64 is written here too: the RFC asks parsers to accept missing padding and non-zero pad bits, which `Data(base64Encoded:)` does not promise.
- The structured-field-tests suite is pinned to `d2631437ac370a3a231be9f1d71aa8bfbf91a007`, the head of `main` on 2026-12-03, and fetched by `script/bootstrap`, never committed.
- Package and module name `WebSecurity`. Rejected: `Security`, which collides with Apple's `Security.framework` module in any file that imports both, as the plan's "Security" component name would.
