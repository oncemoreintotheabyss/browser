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

Secure Contexts ([spec](https://w3c.github.io/webappsec-secure-contexts/), with HTML's "secure context"), Mixed Content ([spec](https://w3c.github.io/webappsec-mixed-content/)), and Upgrade Insecure Requests ([spec](https://w3c.github.io/webappsec-upgrade-insecure-requests/)):

- `Trustworthiness` (`standard`, or with the browser's `authenticatedSchemes` and `trustworthyOrigins`): `isPotentiallyTrustworthy(_:)` for an origin (3.1) and for a URL (3.2), which is what an a priori authenticated URL is.
- `SecureContext.isSecureContext(_:topLevelCreationURL:trustworthiness:)`, with `Global` `.window`, `.worker(ownerIsSecureContext:)`, or `.worklet`.
- `MixedContent` (made per client with `init(clientOrigin:ancestorOrigins:userAllowsMixedContent:trustworthiness:)`, which decides `prohibitsMixedSecurityContexts`, 4.3): `isUpgradeable(destination:initiator:)` (3.1), `upgraded(_:destination:initiator:)` (4.1), `shouldBlockRequest(currentURL:destination:isTopLevelNavigation:)` (4.4), `shouldBlockResponse(responseURL:destination:isTopLevelNavigation:)` (4.5), and `shouldAbortNavigationOrDownload(sourceDocumentURL:responseURLList:)` (5.2).
- `InsecureRequestsPolicy` (`upgradesRequests`, `upgradeInsecureNavigations` of `HostAndPort`), `init(cspList:url:inherited:)` (3.1, 3.3), `upgraded(_:isNavigation:isFormSubmission:targetIsNested:)` (4.1), and `sendsHeader(navigationTo:isPreloadableHSTSHost:trustworthiness:)` (4.1 step 1).

HTTP Strict Transport Security ([RFC 6797](https://www.rfc-editor.org/rfc/rfc6797.html)):

- `StrictTransportSecurity` (`maxAge`, `includeSubDomains`), `init?(parsing:)` (6.1).
- `HSTSStore`, a protocol of `async throws` calls usable from any actor: `receive(_:for:overSecureTransport:)` (8.1, 8.1.1), `isKnownHSTSHost(_:)` (8.2), `isPreloaded(_:)`, `upgraded(_:)` (8.3 under main fetch's conditions), `entries()`, `remove(host:)`, `removeAll()`. Two actors conform: `InMemoryHSTSStore` and `SQLiteHSTSStore(url:clock:preloadList:)`. `HSTSEntry` (`host`, `expiry`, `includeSubDomains`).
- `HSTSClock` (`SystemHSTSClock`), and the preload list seam `HSTSPreloadList` (`entry(forHost:)`, with `HSTSPreloadEntry`), with `EmptyHSTSPreloadList` and `InMemoryHSTSPreloadList`. No list is bundled.

Permissions Policy ([spec](https://w3c.github.io/webappsec-permissions-policy/), read at `w3c/webappsec-permissions-policy@0ee9044`):

- `PermissionsPolicyFeature` (`name`, `defaultAllowlist` `.all` or `.self`) and `PermissionsPolicyRegistry` (the supported features as data; `standard`, or the browser's own).
- `PermissionsPolicyAllowlist` (`isAll`, `expressions`, `selfOrigin`, `srcOrigin`, `matches(_:)`, 4.7).
- `DeclaredPermissionsPolicy` (`declarations`, `reportingConfiguration`), `init(parsingHeader:origin:registry:)` on the structured field parser (9.1, 9.2).
- `PermissionsPolicyDirective.parse(_:containerOrigin:targetOrigin:registry:)` for the `allow` attribute (9.3) and `containerPolicy(allow:allowFullscreen:documentOrigin:declaredOrigin:registry:)` (9.4).
- `PermissionsPolicy` (`inheritedPolicy`, `declaredPolicy`), `init(container:origin:isReportOnly:registry:)` (9.5), `init(container:origin:header:isReportOnly:registry:)` (9.6), `check(_:origin:documentOrigin:)` (9.9), `reportingEndpoint(for:)` (9.11); `PermissionsPolicy.Container` (the container's node document's policies and origin, and the container policy, for 9.7).
- `PermissionsPolicyDocument` (`policy`, `reportOnlyPolicy`, `origin`) with `isFeatureEnabled(_:for:report:)` (9.10), returning whether it is enabled and a `PermissionsPolicyViolation` (`feature`, `disposition`, `endpoint`) to report; `PermissionsPolicyDocument.shouldRequestBeAllowed(toUse:requestOrigin:client:)` (9.15).
- `PermissionsPolicyIntrospection` (7.2, what the `PermissionsPolicy` interface answers): `init(document:)` or `init(container:declaredOrigin:)` for an `<iframe>`, with `allowsFeature(_:origin:)`, `features()`, `allowedFeatures()`, and `allowlist(for:)` (`getAllowlistForFeature`). `PermissionsPolicyDeclaredOrigin.of(documentOrigin:isDocumentOriginSandboxed:sandbox:hasSrcdoc:src:)` (7.2's declared origin).
- `PermissionsPolicy.Container.potentialViolations(declaredOrigin:allowAttribute:srcAttribute:)` (9.12), returning `PermissionsPolicyPotentialViolation`s (`feature`, `disposition`, `endpoint`, `allowAttribute`, `srcAttribute`; 9.14) to report.

Consumed: `WebURL` (URLs and origins, which Fetch also passes around), Foundation, CryptoKit (hash sources), and the system SQLite (`SQLite3`).

## Integration

What Fetch and the document layer must call, and where. WebSecurity never calls them.

### Fetch

Build a `CSPRequest` from the request (`RequestDestination(rawValue: request.destination.rawValue)`, likewise the initiator) and keep the client's `CSPList` on the request (the standard's policy container's CSP list).

Step numbers are main fetch's in `whatwg/fetch` as read on 2026-12-04; the step names are what to look for if they move.

The client also gives the request its `InsecureRequestsPolicy` and a `MixedContent` made from its origin and its ancestors' origins.

- Step 4, "report Content Security Policy violations for request": `cspList.reportViolations(for:)`, and send each violation's reports.
- Step 5, "upgrade request to a potentially trustworthy URL, if appropriate": `insecureRequestsPolicy.upgraded(request.currentURL, isNavigation:isFormSubmission:targetIsNested:)`, and for a navigation request add `Upgrade-Insecure-Requests: 1` when `InsecureRequestsPolicy.sendsHeader(navigationTo:isPreloadableHSTSHost:)`.
- Step 6, "upgrade a mixed content request to a potentially trustworthy URL, if appropriate": `mixedContent.upgraded(request.currentURL, destination:initiator:)`.
- Step 7, on every request and redirect: a network error when `mixedContent.shouldBlockRequest(currentURL:destination:isTopLevelNavigation:)` ("should fetching request be blocked as mixed content") or `cspList.shouldBlock(_:).isBlocked` ("should request be blocked by Content Security Policy").
- Step 10 ("set request's current URL's scheme to https if ... Known HSTS Host"): `request.currentURL = try await hstsStore.upgraded(request.currentURL)`. Step 5's `Upgrade-Insecure-Requests` header asks `await hstsStore.isPreloaded(url.host)` for "preloadable HSTS host".
- HTTP-network fetch, once a response arrives (beside where cookies are stored): `try await hstsStore.receive(values, for: request.currentURL, overSecureTransport:)` with the `Strict-Transport-Security` field lines in order, uncombined, and `overSecureTransport` true only for `https` with no certificate errors.
- Step 20: a network error when `mixedContent.shouldBlockResponse(responseURL: internalResponse.url, ...)` ("should internalResponse to request be blocked as mixed content") or `cspList.shouldBlock(responseAt: internalResponse.url, to:).isBlocked` ("... by Content Security Policy").
- A document response's own list: `CSPList(contentSecurityPolicy:contentSecurityPolicyReportOnly:responseURL:)` from the response's `Content-Security-Policy` and `Content-Security-Policy-Report-Only` values (`headerList.getDecodeAndSplit` is not needed: pass each field line; commas are split here).

### Document layer

The document owns its `CSPList` (the policy container's), adds `<meta>` policies to it with `ContentSecurityPolicy(parsingMetaContent:)`, fills in each violation's `url`, `referrer`, `status`, and source position, fires `securitypolicyviolation` from `CSPViolationReport`, and queues reports.

- Navigation: `shouldBlockNavigation(_:isFormSubmission:)` on the initiator's list before fetching; `shouldBlockNavigationResponse(at:ancestorOrigins:)` on the response's list before creating the document. "Process a navigate response" and "download the hyperlink" abort when `mixedContent.shouldAbortNavigationOrDownload(sourceDocumentURL:responseURLList:)`.
- A new document or worker gets `InsecureRequestsPolicy(cspList:url:inherited:)`, inheriting its embedding document's, and answers `isSecureContext` with `SecureContext.isSecureContext(_:topLevelCreationURL:)`.
- The browser resolves `localhost` and `*.localhost` to loopback, which `Trustworthiness` assumes (let-localhost-be-localhost).
- Permissions Policy: when a document is created, its policy is `PermissionsPolicy(container:origin:header:)` with the response's `Permissions-Policy` value (and a report-only one from `Permissions-Policy-Report-Only` with `isReportOnly: true`). For a child navigable, `container` holds the parent document's policies and origin and `PermissionsPolicyDirective.containerPolicy(allow:allowFullscreen:documentOrigin:declaredOrigin:)` from the `<iframe>`'s attributes; a top-level document passes nil. Every feature check (fullscreen, autoplay, payment, and so on) asks `PermissionsPolicyDocument.isFeatureEnabled(_:for:)` and reports the violation it returns. `document.permissionsPolicy` and `iframe.permissionsPolicy` answer from `PermissionsPolicyIntrospection`. When an `<iframe>` navigates, report its container's `potentialViolations(declaredOrigin:allowAttribute:srcAttribute:)`. Fetch asks `shouldRequestBeAllowed(toUse:requestOrigin:client:)` before sending a Client Hint.
- `<script>`, `<style>`, event handler attributes, and `style` attributes: `shouldBlockInline(_:type:source:)`.
- `<base href>`: `shouldBlockBase(_:)`. `eval` and `Function`: `shouldBlockStringCompilation(source:)`. WebAssembly compilation: `shouldBlockWasmCompilation()`.

## Seams

- The script directives' "potentially report hash" (`'report-sha256'` and friends) needs the response body and the Reporting API: not done.
- Trusted Types (`'trusted-types-eval'`, `require-trusted-types-for`, `trusted-types`) is not done; string compilation is checked without it.
- `connect-src` for WebTransport with a hash list (`'unsafe-webtransport-hashes'`) is not done: `CSPRequest` has no mode.
- `sandbox` is parsed and kept; turning it into HTML's sandboxing flags and the worker initialization check are the document layer's.
- Permissions Policy: workers and worklets (an open spec issue), and `document.domain` ("same origin-domain" is "same origin" here) are not done. The standard registry holds seven features; the browser adds the others with their default allowlists as it implements them.

## Conformance

Run `script/bootstrap` once, then `script/test`. How many pass is on [the conformance site's networking page](https://oncemoreintotheabyss.github.io/browser/spec/networking/), one row per suite below.

- [httpwg/structured-field-tests](https://github.com/httpwg/structured-field-tests) at `d2631437ac370a3a231be9f1d71aa8bfbf91a007` (BSD 3-clause, IETF Trust), read as data. Every file at the root is parsed, and what parses is compared with `expected` and serialized back to `canonical` (or `raw`); `serialisation-tests/` is serialized.
- web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`, the commit the other packages pin, fetched for `content-security-policy`, `mixed-content`, `permissions-policy`, and `secure-contexts`. Their tests are scripted pages, so the data-shaped cases are ported by hand to `Tests/Fixtures/`, each citing its upstream file, with wptserve's substitutions written out. The fixtures follow.
- `content-security-policy/requests.json`: request checks (`generic/only-valid-whitespaces-are-allowed.html`, `generic/invalid-characters-in-policy.html`, `generic/case-insensitive-scheme.sub.html`, `generic/source-list-wildcard-host-and-port.https.sub.html`, `generic/src-trailing-dot.sub.any.js`, `parsing/invalid-bytes.html`, `parsing/invalid-directive.html`, `img-src/`, `script-src/script-src-strict_dynamic_discard_source_expressions.html`, `script-src/script-src-sri_hash.sub.html`, `worker-src/dedicated-*`), each delivered by `<meta>`, by header, or both, as upstream does.
- The generated `mixed-content/gen/` and `upgrade-insecure-requests/gen/` files whose scenarios run in the top-level document (`top.meta/`, `top.http-rp/`), read as data (`GeneratedTestFile`: the `TestCase([...])` array, parsed by JSParser, and the page's `Content-Security-Policy` from its `<meta>` or `.headers` file), each scenario run through main fetch's security steps (`SecurityFeaturesFetch`, which writes out wptserve's ports so a "downgrade" origin only loads when upgraded) and each file reported under its own path. The generated files for frames, srcdoc documents, and workers are reported as not run yet.
- The generated `content-security-policy/gen/` files (all top-level), read the same way and run through `CSPGeneratedFetch`: each subresource's requests checked by the page's CSP list before the request, on each redirect, and on the response, two subtests per scenario (blocked or not, and one violation when blocked, none otherwise).
- `permissions-policy/header-policy.json`: checks from `permissions-policy-header-policy-*.https.sub.html`: subframes (a top-level document's header, an `<iframe>`'s `allow`, and its origin) and the document's `getAllowlistForFeature`. The failure is `declined`'s, which expects the allowlist in sorted order; it is returned in the header's order, as the spec's algorithm builds it.
- `permissions-policy/frame-policy.json`: `iframe.permissionsPolicy.allowedFeatures()` checks from `permissions-policy-frame-policy-*.https.sub.html` (header, `src`, `srcdoc`, `allow`, `allowfullscreen`, and `sandbox`), written out from their scripts' loops.
- `permissions-policy/nested-header-policy.json`: checks from `permissions-policy-nested-header-policy-*.https.sub.html` (a frame in a frame, each with its own header).
- `content-security-policy/inline.json`: inline checks (`unsafe-hashes/`, `script-src/non-nonceable-elements.html`, `script-src/nonce-with-trailing-characters-blocked.html`, `parsing/keyword-source-with-trailing-characters.html`).

The ratchet runs on ConformanceRunner (`Support/Ratchet.swift`, whose `Ratchet` and `Outcome` shadow ConformanceRunner's in this target): `Tests/ExpectedFailures/` mirrors upstream paths, one text file per upstream file, one failing case per line. `CONFORMANCE_RATCHET=tighten script/test` drops the cases that pass, and `CONFORMANCE_RATCHET=record` rewrites the lists; check that the diff only removes lines. Results are reported as "structured-field-tests" and as one row per web-platform-tests directory: "wpt content-security-policy", "wpt mixed-content", "wpt permissions-policy", "wpt secure-contexts", and "wpt upgrade-insecure-requests". The ported cases are checked and count under the upstream files they came from (`PortedFiles`), keeping the fixtures' names and padded with skips up to each file's counted subtests (`WPTPortedFile.padded`), and every subtest of every other test file of the five directories is skipped (`WPTNotRunYetTests`), so each row measures its whole suite. "wpt document-policy", "wpt hsts", "wpt https-upgrades", "wpt sanitizer-api", "wpt trusted-types", and "wpt x-frame-options" are counted the same way, with nothing run yet (#928).

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **Permissions Policy introspection** (issue 333). The spec leaves "allowed by policy for origin" undefined: a document answers with check permissions policy (9.9), which falls back to the default allowlist; a frame's observable policy has no declarations and was inherited at the declared origin, so it answers with its feature value (9.8), as an opaque declared origin (`data:`, sandboxed) could never be "same origin" with itself here. `getAllowlistForFeature` returns a declared allowlist even where the feature is not allowed for the document's origin, skipping the spec's step 4, as `permissions-policy-header-policy-declined.https.sub.html` expects; an undeclared feature's allowlist, which the spec leaves undefined, is its default (`*` or the document's origin) when allowed and empty otherwise.

- **A generated CSP scenario's worker imports and worklet modules are checked by the document's list** (issue 1044), with the worker's or worklet's destination: HTML fetches a module worker's and a worklet's descendants with the outside settings object as the fetch client. An `-import` kind first fetches its same-origin importing module, an `-import-data` kind its `data:` module, and a blocked first fetch ends the scenario. The `securitypolicyviolation` event count is the violations the checks return. Rejected: checking imports under the worker's own (empty) list, which the upstream expectations contradict.

- **The generated security-features files run one by one** (issue 1042), replacing the `spec.src.json` evaluation, which counted every case twice: once as the JSON's own result and again inside the generated files reported as not run. Mixed content went from 468 of 2,752 to 542 of 2,284, Upgrade Insecure Requests from 492 of 1,474 to 324 of 982. The generated page is read with the repo's parsers (issue 1353): `HTMLParser`'s tokenizer for the `<meta>` and the inline scripts, `JSParser` for the `TestCase(...)` call's array of object literals, both test-only dependencies. This reverses the first version, which matched the `<meta>`'s line and the array's brackets as text: it worked only while the generator kept its formatting, and would misread silently when it changed.

- **Ported cases are reported under the upstream files they came from** (issue 606), not as the fixture they live in: a case's file is its name up to the first colon and space, or the fixture group's `file`. A file's upstream total is its counted subtests, or the cases run from it when more (a case run once per delivery). A group that names a directory (`img-src/`, `worker-src/`) names each case after its file in it (issue 1042). The ratchet lists stay per fixture. Rejected: one result per fixture (the report could not tell which upstream files are covered).

- **The "wpt mixed-content" and "wpt upgrade-insecure-requests" rows' upstream totals are their whole directories** (issue 584). `WPTNotRunYetTests` reports every test file not run as not run yet, with its subtests counted in JavaScriptCore through the test-only dependency on `WPTSubtests`; the bootstrap fetches `common` and `resources` for it. A file the counter finds no subtest in counts one; a lower bound is reported as it is. Rejected: the `spec.src.json` data alone as the row, which shows ✅ with no generated test run.

- The Permissions Policy feature registry is data the browser passes in (`PermissionsPolicyRegistry`), and the standard one lists only the seven features whose default allowlist could be checked in a spec or a web-platform-tests default-policy test. Rejected: copying the companion `features.md` list, which names about sixty features but not their defaults; guessing defaults would silently enable features in cross-origin frames.
- A `Permissions-Policy` member whose value is a lone string is read as a one-item list, as the structured header serialization (5.2) allows; the construct algorithm (9.2) alone would give it an empty allowlist.
- An `allow` attribute origin whose host holds `*` is ignored: the attribute serialization forbids it (5.1), and `permissions-policy-header-policy-allowed-for-wildcard.https.sub.html` expects it. The header keeps wildcard host sources, which that test also expects.
- Permissions-source-expressions are `CSPSourceExpression` scheme and host sources, matched with CSP's URL matching, as the spec defines them.

- HSTS follows `Cookies`' shape: a public `async` store protocol, an in-memory and an SQLite actor, and the algorithms written once (`HSTSPolicy`) against an internal synchronous `HSTSTable`, so a response's header is checked and applied in one step. The SQLite wrapper is copied from `Cookies` (itself a copy of `BrowserData`'s), with `SQLiteError` made internal so a module importing both packages sees one public `SQLiteError`. Rejected: depending on `Cookies` for it (an unrelated contract), and a shared SQLite package now (a separate task, for when Storage needs one too; all copies move there then).
- Known HSTS Host names are stored ASCII lowercase without a trailing dot, so `a.example.` matches `a.example`, as browsers do; RFC 6797 compares labels and does not say.
- A `max-age` beyond 2^31 seconds is taken as 2^31, as RFC 9111 section 1.2.2 allows for delta-seconds. A field with a repeated directive (in any case), a valued `includeSubDomains`, or anything outside the grammar is ignored as a whole (6.1 rule 4); only a response's first field line counts (8.1), so Fetch passes the lines uncombined.
- Preloaded hosts are Known HSTS Hosts whatever the store holds: `max-age=0` cannot remove a preloaded host. No list is bundled; the seam is `HSTSPreloadList`.
- Expired entries are evicted when a lookup meets them and by `entries()` (8.1.1), not by a timer.

- `file:` URLs are potentially trustworthy, as Secure Contexts says user agents should treat them. `WebURL` gives them an opaque origin (the URL standard leaves it to the implementation), which would end the origin algorithm at its first step, so the URL check answers for `file:` itself.
- `localhost` and `*.localhost` are potentially trustworthy: the browser is to resolve them to loopback only (let-localhost-be-localhost), which Fetch must honor.
- `block-all-mixed-content` is obsolete and has no effect, as the Mixed Content spec now upgrades or blocks everything; the `opt-in` deliveries in `mixed-content/spec.src.json` expect the same results as none.
- The insecure requests policy is a value (`InsecureRequestsPolicy`) the caller keeps on its environment and copies into nested browsing contexts, rather than state here, since there are no environments here.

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
