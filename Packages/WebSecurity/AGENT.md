# WebSecurity

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The web's security policies as data and algorithms, for Fetch and the document layer to call: Content Security Policy Level 3, Mixed Content and Secure Contexts, HTML's `X-Frame-Options`, HSTS (RFC 6797), and Permissions Policy, with Structured Field Values for HTTP (RFC 9651), which Permissions Policy is written in.
This is component P5 in `project/PLAN.md`.

Not here: fetching, sending violation reports (they are data here), documents, and anything that decides what a page sees in JavaScript.

## Contract

Exposed, all `Sendable` value types:

- `StructuredField`: RFC 9651's types, `BareItem` (`integer`, `decimal` as an exact `Decimal`, `string`, `token`, `byteSequence`, `boolean`, `date`, `displayString`), `Item`, `Parameters` and `Parameter`, `InnerList`, `Member`, `List`, `Dictionary` and `DictionaryMember`.
  `List(parsing:)`, `Dictionary(parsing:)`, and `Item(parsing:)` parse a field value (several field lines joined by `", "`) and return nil on failure; `serialized` serializes, nil when a value cannot be.

Content Security Policy Level 3 ([spec](https://w3c.github.io/webappsec-csp/), read at `w3c/webappsec-csp@e3461f7`; section numbers are the rendered spec's):

- `ContentSecurityPolicy` (a policy: `directives`, `disposition` `.enforce` or `.report`, `source` `.header` or `.meta`, `serialized`), `init(parsing:source:disposition:)` (2.2.1), `policies(parsingHeaderValues:disposition:)` (one field's values split on commas), and `init?(parsingMetaContent:)` (HTML's `<meta>` processing, which drops `report-uri`, `frame-ancestors`, and `sandbox`).
- `CSPDirective` (`name`, `value`, `sourceList`), `CSPSourceExpression` (`wildcard`, `scheme`, `host` with `CSPHostSource`, `keyword` with `CSPKeyword`, `nonce`, `hash` with `CSPHashAlgorithm`).
- `CSPList` (`policies`, `selfOrigin`), `init(contentSecurityPolicy:contentSecurityPolicyReportOnly:responseURL:)` (2.2.2), and its checks, each returning a `CSPCheckResult` (`isBlocked`, `violations`): `shouldBlock(_:)` (4.1.2), `reportViolations(for:)` (4.1.1), `shouldBlock(responseAt:to:)` (4.1.3), `shouldBlockInline(_:type:source:)` (4.2.3), `shouldBlockNavigation(_:isFormSubmission:)` (4.2.4), `shouldBlockNavigationResponse(at:ancestorOrigins:)` (`frame-ancestors`, 6.4.2.1), `shouldBlockBase(_:)` (6.3.1.1), `shouldBlockStringCompilation(source:)` (4.4.1), `shouldBlockWasmCompilation()` (4.5.1), and `shouldBlockRTCConnection` (4.3.1).
- `CSPRequest` (what CSP reads from a Fetch request: `url`, `currentURL`, `destination`, `initiator`, `nonce`, `integrityMetadata`, `parserMetadata`, `redirectCount`), `RequestDestination`, `RequestInitiator`, and `ParserMetadata`, whose raw values are Fetch's.
- `CSPInlineElement` (what an inline check reads from an element: `isScript`, `attributes`, `nonce`, `hadDuplicateAttribute`, `isParserInserted`, `isNonceable`) and `CSPInlineType`.
- `CSPEffectiveDirective`: `forRequest(destination:initiator:)`, `forInline(_:)`, `fallbackList(_:)`, `shouldExecute(_:_:in:)` (6.8).
- `CSPViolation` (`policy`, `effectiveDirective`, `resource`, `sample`, and the fields only the caller knows: `url`, `referrer`, `status`, `sourceFile`, `lineNumber`, `columnNumber`; `reportURIEndpoints`, `reportToGroup`) and `CSPViolationReport` (the event's and report body's fields, `stripped(_:)`, `deprecatedSerialization` for `report-uri`).
- `CSPEmbeddedEnforcement` ([CSP: Embedded Enforcement](https://w3c.github.io/webappsec-cspee/)): `requiredCSP(attribute:containerRequiredCSP:containerOrigin:)` (2.3.1), `isValidAttributeValue(_:containerRequiredCSP:containerOrigin:)` (2.1), `isBlocked(responseURL:responsePolicies:allowCSPFrom:requestOrigin:requiredCSP:)` (5.1), `allowsBlanketEnforcement(responseURL:allowCSPFrom:requestOrigin:)` (5.2), and `policyToEnforce(requiredCSP:responseURL:responsePolicies:)` (HTML integration step 10), on the intersection and subsumption of section 4, which depart from the draft where its algorithms contradict CSP and upstream's tests (see `decisions/`).

Secure Contexts ([spec](https://w3c.github.io/webappsec-secure-contexts/), with HTML's "secure context"), Mixed Content ([spec](https://w3c.github.io/webappsec-mixed-content/)), and Upgrade Insecure Requests ([spec](https://w3c.github.io/webappsec-upgrade-insecure-requests/)):

- `Trustworthiness` (`standard`, or with the browser's `authenticatedSchemes` and `trustworthyOrigins`): `isPotentiallyTrustworthy(_:)` for an origin (3.1) and for a URL (3.2), which is what an a priori authenticated URL is.
- `SecureContext.isSecureContext(_:topLevelCreationURL:trustworthiness:)`, with `Global` `.window`, `.worker(ownerIsSecureContext:)`, or `.worklet`.
- `MixedContent` (made per client with `init(clientOrigin:ancestorOrigins:userAllowsMixedContent:trustworthiness:)`, which decides `prohibitsMixedSecurityContexts`, 4.3): `isUpgradeable(destination:initiator:)` (3.1), `upgraded(_:destination:initiator:)` (4.1), `shouldBlockRequest(currentURL:destination:isTopLevelNavigation:)` (4.4), `shouldBlockResponse(responseURL:destination:isTopLevelNavigation:)` (4.5), and `shouldAbortNavigationOrDownload(sourceDocumentURL:responseURLList:)` (5.2).
- `InsecureRequestsPolicy` (`upgradesRequests`, `upgradeInsecureNavigations` of `HostAndPort`), `init(cspList:url:inherited:)` (3.1, 3.3), `upgraded(_:isNavigation:isFormSubmission:targetIsNested:)` (4.1), and `sendsHeader(navigationTo:isPreloadableHSTSHost:trustworthiness:)` (4.1 step 1).

Subresource Integrity ([spec](https://w3c.github.io/webappsec-subresource-integrity/)), the part Content Security Policy and Fetch share:

- `IntegrityMetadata`: `parse(_:)` into `Item`s (a `CSPHashAlgorithm` and a base64 value), `strongest(_:)`, `matches(_:metadata:)` for a body's bytes, `signatureKeys(_:)` for its Ed25519 public keys, and `hasValidItem(_:)`.
  Fetch checks responses with it.

X-Frame-Options ([HTML](https://html.spec.whatwg.org/multipage/document-lifecycle.html#the-x-frame-options-header)):

- `XFrameOptions.allowsFraming(values:cspList:destinationOrigin:containerOrigins:)`: "check a navigation response's adherence to `X-Frame-Options`", given the values got, decoded, and split, the response's CSP list (an enforced `frame-ancestors` replaces the check), and the container documents' origins, nearest first.

HTTP Strict Transport Security ([RFC 6797](https://www.rfc-editor.org/rfc/rfc6797.html)):

- `StrictTransportSecurity` (`maxAge`, `includeSubDomains`), `init?(parsing:)` (6.1).
- `HSTSStore`, a protocol of `async throws` calls usable from any actor: `receive(_:for:overSecureTransport:)` (8.1, 8.1.1), `isKnownHSTSHost(_:)` (8.2), `isPreloaded(_:)`, `upgraded(_:)` (8.3 under main fetch's conditions), `entries()`, `remove(host:)`, `removeAll()`.
  Two actors conform: `InMemoryHSTSStore` and `SQLiteHSTSStore(url:clock:preloadList:)`.
  `HSTSEntry` (`host`, `expiry`, `includeSubDomains`).
- `HSTSClock` (`SystemHSTSClock`), and the preload list seam `HSTSPreloadList` (`entry(forHost:)`, with `HSTSPreloadEntry`), with `EmptyHSTSPreloadList` and `InMemoryHSTSPreloadList`.
  No list is bundled.

Permissions Policy ([spec](https://w3c.github.io/webappsec-permissions-policy/), read at `w3c/webappsec-permissions-policy@0ee9044`):

- `PermissionsPolicyFeature` (`name`, `defaultAllowlist` `.all` or `.self`) and `PermissionsPolicyRegistry` (the supported features as data; `standard`, or the browser's own).
- `PermissionsPolicyAllowlist` (`isAll`, `expressions`, `selfOrigin`, `srcOrigin`, `matches(_:)`, 4.7).
- `DeclaredPermissionsPolicy` (`declarations`, `reportingConfiguration`), `init(parsingHeader:origin:registry:)` on the structured field parser (9.1, 9.2).
- `PermissionsPolicyDirective.parse(_:containerOrigin:targetOrigin:registry:)` for the `allow` attribute (9.3) and `containerPolicy(allow:allowFullscreen:documentOrigin:declaredOrigin:registry:)` (9.4).
- `PermissionsPolicy` (`inheritedPolicy`, `declaredPolicy`), `init(container:origin:isReportOnly:registry:)` (9.5), `init(container:origin:header:isReportOnly:registry:)` (9.6), `check(_:origin:documentOrigin:)` (9.9), `reportingEndpoint(for:)` (9.11); `PermissionsPolicy.Container` (the container's node document's policies and origin, and the container policy, for 9.7).
- `PermissionsPolicyDocument` (`policy`, `reportOnlyPolicy`, `origin`) with `isFeatureEnabled(_:for:report:)` (9.10), returning whether it is enabled and a `PermissionsPolicyViolation` (`feature`, `disposition`, `endpoint`) to report; `PermissionsPolicyDocument.shouldRequestBeAllowed(toUse:requestOrigin:client:)` (9.15).
- `PermissionsPolicyIntrospection` (7.2, what the `PermissionsPolicy` interface answers): `init(document:)` or `init(container:declaredOrigin:)` for an `<iframe>`, with `allowsFeature(_:origin:)`, `features()`, `allowedFeatures()`, and `allowlist(for:)` (`getAllowlistForFeature`).
  `PermissionsPolicyDeclaredOrigin.of(documentOrigin:isDocumentOriginSandboxed:sandbox:hasSrcdoc:src:)` (7.2's declared origin).
- `PermissionsPolicy.Container.potentialViolations(declaredOrigin:allowAttribute:srcAttribute:)` (9.12), returning `PermissionsPolicyPotentialViolation`s (`feature`, `disposition`, `endpoint`, `allowAttribute`, `srcAttribute`; 9.14) to report.

Storage Access ([spec](https://privacycg.github.io/storage-access/), read on 2027-01-01):

- `StorageAccessContext`, a document and its top-level origin: `canAccessUnpartitionedCookies(setting:permission:)` (what `hasStorageAccess()` answers), `requestDecision(setting:permission:hasTransientActivation:)` (what `requestStorageAccess()` does: grant, deny, or prompt), and `keepsStorageAccess(…)` for a navigation.
- `StorageAccessEligibility`, which Fetch keeps on a request: `init(client:requestOrigin:url:isAllowedByPermissionsPolicy:)` and `redirected(from:to:)`.
  Nothing calls either yet: the bindings are #2673, the headers #2672.

HTML sanitization's configuration ([HTML](https://html.spec.whatwg.org/#html-sanitization), read on 2026-12-25; the Sanitizer API moved there from WICG):

- `SanitizerConfig`, a canonical configuration: `init?(configuring:permissiveDefaults:)` ("configure", nil where the constructor throws), the `Sanitizer` methods as mutating methods returning whether they changed it (`allowElement`, `removeElement`, `replaceElementWithChildren`, `allowAttribute`, `removeAttribute`, `allowProcessingInstruction`, `removeProcessingInstruction`, `setComments`, `setDataAttributes`, `setJavascriptURLs`, `removeUnsafe`), `sortedForGet`, and `forParsing(_:safe:)` ("get a sanitizer config from options" once the options have given a configuration).
- What the HTML parser asks it (#3189): `action(forElement:namespace:)`, a `SanitizerAction`; `allowsAttribute(localName:namespace:value:elementLocalName:elementNamespace:)`; `allowsComments`; `allowsProcessingInstruction(target:)`.
- `SanitizerConfigInput`, the dictionary a script gives after Web IDL conversion (with `SanitizerElementInput` and `SanitizerNameInput`), and `SanitizerConfigInput.builtInSafeDefault`, the "default" preset; `SanitizerName` and `SanitizerElement`, the canonical items.
  The tree walk is the parser's, not this package's (see `decisions/`).

Consumed: `WebURL` (URLs and origins, which Fetch also passes around), `Infra` (its code point classes, ASCII whitespace and case, strictly split, code unit prefix and suffix, and the JSON serializer for CSP reports), `JSNumerics` (Number::toString, for the numbers in those reports), Foundation, CryptoKit (hash sources), and the system SQLite (`SQLite3`).

## Integration

What Fetch and the document layer must call, and where.
WebSecurity never calls them.

### Fetch

Build a `CSPRequest` from the request (`RequestDestination(rawValue: request.destination.rawValue)`, likewise the initiator) and keep the client's `CSPList` on the request (the standard's policy container's CSP list).

Step numbers are main fetch's in `whatwg/fetch` as read on 2026-12-04; the step names are what to look for if they move.

The client also gives the request its `InsecureRequestsPolicy` and a `MixedContent` made from its origin and its ancestors' origins.

- Step 4, "report Content Security Policy violations for request": `cspList.reportViolations(for:)`, and send each violation's reports.
- Step 5, "upgrade request to a potentially trustworthy URL, if appropriate": `insecureRequestsPolicy.upgraded(request.currentURL, isNavigation:isFormSubmission:targetIsNested:)`, and for a navigation request add `Upgrade-Insecure-Requests: 1` when `InsecureRequestsPolicy.sendsHeader(navigationTo:isPreloadableHSTSHost:)`.
- Step 6, "upgrade a mixed content request to a potentially trustworthy URL, if appropriate": `mixedContent.upgraded(request.currentURL, destination:initiator:)`.
- Step 7, on every request and redirect: a network error when `mixedContent.shouldBlockRequest(currentURL:destination:isTopLevelNavigation:)` ("should fetching request be blocked as mixed content") or `cspList.shouldBlock(_:).isBlocked` ("should request be blocked by Content Security Policy").
- Step 10 ("set request's current URL's scheme to https if ...
  Known HSTS Host"): `request.currentURL = try await hstsStore.upgraded(request.currentURL)`.
  Step 5's `Upgrade-Insecure-Requests` header asks `await hstsStore.isPreloaded(url.host)` for "preloadable HSTS host".
- HTTP-network fetch, once a response arrives (beside where cookies are stored): `try await hstsStore.receive(values, for: request.currentURL, overSecureTransport:)` with the `Strict-Transport-Security` field lines in order, uncombined, and `overSecureTransport` true only for `https` with no certificate errors.
- Step 20: a network error when `mixedContent.shouldBlockResponse(responseURL: internalResponse.url, ...)` ("should internalResponse to request be blocked as mixed content") or `cspList.shouldBlock(responseAt: internalResponse.url, to:).isBlocked` ("... by Content Security Policy").
- A document response's own list: `CSPList(contentSecurityPolicy:contentSecurityPolicyReportOnly:responseURL:)` from the response's `Content-Security-Policy` and `Content-Security-Policy-Report-Only` values (`headerList.getDecodeAndSplit` is not needed: pass each field line; commas are split here).

### Document layer

The document owns its `CSPList` (the policy container's), adds `<meta>` policies to it with `ContentSecurityPolicy(parsingMetaContent:)`, fills in each violation's `url`, `referrer`, `status`, and source position, fires `securitypolicyviolation` from `CSPViolationReport`, and queues reports.

- Navigation: `shouldBlockNavigation(_:isFormSubmission:)` on the initiator's list before fetching; `shouldBlockNavigationResponse(at:ancestorOrigins:)` on the response's list before creating the document, and for a child navigable `XFrameOptions.allowsFraming(values:cspList:destinationOrigin:containerOrigins:)` with the response's `X-Frame-Options` values.
  "Process a navigate response" and "download the hyperlink" abort when `mixedContent.shouldAbortNavigationOrDownload(sourceDocumentURL:responseURLList:)`.
- A new document or worker gets `InsecureRequestsPolicy(cspList:url:inherited:)`, inheriting its embedding document's, and answers `isSecureContext` with `SecureContext.isSecureContext(_:topLevelCreationURL:)`.
- The browser resolves `localhost` and `*.localhost` to loopback, which `Trustworthiness` assumes (let-localhost-be-localhost).
- Permissions Policy: when a document is created, its policy is `PermissionsPolicy(container:origin:header:)` with the response's `Permissions-Policy` value (and a report-only one from `Permissions-Policy-Report-Only` with `isReportOnly: true`).
  For a child navigable, `container` holds the parent document's policies and origin and `PermissionsPolicyDirective.containerPolicy(allow:allowFullscreen:documentOrigin:declaredOrigin:)` from the `<iframe>`'s attributes; a top-level document passes nil.
  Every feature check (fullscreen, autoplay, payment, and so on) asks `PermissionsPolicyDocument.isFeatureEnabled(_:for:)` and reports the violation it returns.
  `document.permissionsPolicy` and `iframe.permissionsPolicy` answer from `PermissionsPolicyIntrospection`.
  When an `<iframe>` navigates, report its container's `potentialViolations(declaredOrigin:allowAttribute:srcAttribute:)`.
  Fetch asks `shouldRequestBeAllowed(toUse:requestOrigin:client:)` before sending a Client Hint.
- `<script>`, `<style>`, event handler attributes, and `style` attributes: `shouldBlockInline(_:type:source:)`.
- `<base href>`: `shouldBlockBase(_:)`.
  `eval` and `Function`: `shouldBlockStringCompilation(source:)`.
  WebAssembly compilation: `shouldBlockWasmCompilation()`.
- CSP Embedded Enforcement, navigating a child navigable: `CSPEmbeddedEnforcement.requiredCSP(attribute:containerRequiredCSP:containerOrigin:)` from the `<iframe>`'s `csp` attribute, sent as `Sec-Required-CSP` and kept in the navigation params; `isBlocked(responseURL:responsePolicies:allowCSPFrom:requestOrigin:requiredCSP:)` beside the `X-Frame-Options` check; `policyToEnforce(requiredCSP:responseURL:responsePolicies:)` added to the new document's CSP list, whose policy container keeps the required CSP for its own frames.

## Seams

- The script directives' "potentially report hash" (`'report-sha256'` and friends) needs the response body and the Reporting API: not done.
- Trusted Types' CSP checks (#2678) are `CSPList`'s: whether `trusted-types` blocks creating a policy, whether `require-trusted-types-for` needs trusted types for a sink group, and the violation a sink type mismatch makes.
  The Trusted Types API lives in JavaScriptCoreEngine's bindings, which ask the page for these checks through ScriptEngineInterface's `TrustedTypesEnforcement` (#2681); the trusted-types ratchet answers with them.
  `shouldBlockStringCompilation(source:)` honors `'trusted-types-eval'`, but making the source compliant first, through the default policy, is its caller's (#2545).
- `connect-src` for WebTransport with a hash list (`'unsafe-webtransport-hashes'`) is not done: `CSPRequest` has no mode.
- `sandbox` is parsed and kept; turning it into HTML's sandboxing flags and the worker initialization check are the document layer's.
- Permissions Policy: workers and worklets (an open spec issue), and `document.domain` ("same origin-domain" is "same origin" here) are not done.
  The standard registry holds seven features; the browser adds the others with their default allowlists as it implements them.

## Conformance

Run `script/bootstrap` once, then `script/test`.
The tests are two targets: `WebSecurityTests` holds the unit tests, and `WebSecurityConformanceTests` the ratchets (the generated and ported web-platform-tests files and the structured-field tests), with everything only they need (ConformanceRunner, HTMLParser, JSParser, MIMESniffing, WPTSubtests) and the tests of their own support.
`swift test --filter WebSecurityTests` is the fast loop; `script/test` runs both.
The Content Security Policy checks of a page run through WPTTestharness are a product of their own, `WPTPagePolicies` (#4151), so that a package with what this one cannot have, such as Fetch and its wptserve, runs pages with the same checks: give `PageDocumentPolicies(page:)` to the run as its `policies`, and its `computedStyle` as the page's style.
A fetcher that checks requests itself, at each redirect too, asks `cspList(of:in:)` for the document's policies and gives the run a `requestPolicy` of nil, as Fetch's does.
How many pass is on [the conformance site's networking page](https://oncemoreintotheabyss.github.io/browser/spec/networking/), one row per suite below.

- [httpwg/structured-field-tests](https://github.com/httpwg/structured-field-tests) at `d2631437ac370a3a231be9f1d71aa8bfbf91a007` (BSD 3-clause, IETF Trust), read as data.
  Every file at the root is parsed, and what parses is compared with `expected` and serialized back to `canonical` (or `raw`); `serialisation-tests/` is serialized.
- web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`, the commit the other packages pin, fetched for `content-security-policy`, `mixed-content`, `permissions-policy`, and `secure-contexts`.
  Their tests are scripted pages, so the data-shaped cases are ported by hand to `Tests/Fixtures/`, each citing its upstream file, with wptserve's substitutions written out.
  The fixtures follow.
- `content-security-policy/requests.json`: request checks (`generic/only-valid-whitespaces-are-allowed.html`, `generic/invalid-characters-in-policy.html`, `generic/case-insensitive-scheme.sub.html`, `generic/source-list-wildcard-host-and-port.https.sub.html`, `generic/src-trailing-dot.sub.any.js`, `parsing/invalid-bytes.html`, `parsing/invalid-directive.html`, `img-src/`, `script-src/script-src-strict_dynamic_discard_source_expressions.html`, `script-src/script-src-sri_hash.sub.html`, `worker-src/dedicated-*`), each delivered by `<meta>`, by header, or both, as upstream does.
- The generated `mixed-content/gen/` and `upgrade-insecure-requests/gen/` files, read as data (`GeneratedTestFile`: the `TestCase([...])` array, parsed by JSParser on a deep-stack thread, and the page's `Content-Security-Policy` from its `<meta>` or `.headers` file), each scenario run through main fetch's security steps (`SecurityFeaturesFetch`, which writes out wptserve's ports so a "downgrade" origin only loads when upgraded) and each file reported under its own path.
  A scenario's `source_context_list` (a frame, `about:blank`, srcdoc, or `data:` frame, or a worker) becomes the client it fetches from (`SecurityFeaturesContext`): its origin, its ancestors' origins, the CSP list it keeps or inherits, and the insecure requests policy it inherits.
  A worker's mixed content follows its owner's as well as its own origin, where Mixed Content 4.3 as written would not restrict a `data:` worker (`decisions/a-data-worker-s-mixed-content-follows-its-owner.md`).
- The generated `content-security-policy/gen/` files (all top-level), read the same way and run through `CSPGeneratedFetch`: each subresource's requests checked by the page's CSP list before the request, on each redirect, and on the response, two subtests per scenario (blocked or not, and one violation when blocked, none otherwise).
- `permissions-policy/header-policy.json`: checks from `permissions-policy-header-policy-*.https.sub.html`: subframes (a top-level document's header, an `<iframe>`'s `allow`, and its origin) and the document's `getAllowlistForFeature`.
  The failure is `declined`'s, which expects the allowlist in sorted order; it is returned in the header's order, as the spec's algorithm builds it.
- `permissions-policy/frame-policy.json`: `iframe.permissionsPolicy.allowedFeatures()` checks from `permissions-policy-frame-policy-*.https.sub.html` (header, `src`, `srcdoc`, `allow`, `allowfullscreen`, and `sandbox`), written out from their scripts' loops.
- `content-security-policy/embedded-enforcement/`: the files whose subtests are a `tests` array (the subsumption files, `required_csp-header*.html`, `required-csp-header-cascade.html`, `allow_csp_from-header.html`), the array read by running the page's inline scripts and its helper in JavaScriptCore with the harness stubbed out (`EmbeddedEnforcementPage`), each test's frame navigated as HTML does (`EmbeddedEnforcementFrame`).
  `WPTCSPPageTests` runs the directory's other files whole; what fails needs an iframe's `csp` attribute (#4024) and its enforcement in a page's frames (#3904).
  The rest need the DOM and frames: `iframe-csp-attribute.html`, `blocked-iframe-are-cross-origin.html`, `change-csp-attribute-and-history-navigation.html`, and `idlharness.window.js`.
- `permissions-policy/nested-header-policy.json`: checks from `permissions-policy-nested-header-policy-*.https.sub.html` (a frame in a frame, each with its own header).
- `content-security-policy/inline.json`: inline checks (`unsafe-hashes/`, `script-src/non-nonceable-elements.html`, `script-src/nonce-with-trailing-characters-blocked.html`, `parsing/keyword-source-with-trailing-characters.html`).
- `x-frame-options/frames.json`: every file of `x-frame-options/`, its `xfo_simple_tests` calls expanded and named as `support/helper.sub.js` does and its nested and redirect cases written out as frames, each frame checked with `frame-ancestors` and `XFrameOptions` (`XFrameOptionsConformanceTests`, matched to upstream's subtests by name).
  The test target splits the field values with MIMESniffing's `splitHeaderValue`, Fetch's "get, decode, and split"; it cannot depend on Fetch, which depends on this package.

The ratchet runs on ConformanceRunner (`Support/Ratchet.swift`, whose `Ratchet` and `Outcome` shadow ConformanceRunner's in this target): `Tests/ExpectedFailures/` mirrors upstream paths, one text file per upstream file, one failing case per line.
`CONFORMANCE_RATCHET=tighten script/test` drops the cases that pass, and `CONFORMANCE_RATCHET=record` rewrites the lists; check that the diff only removes lines.
Results are reported as "structured-field-tests" and as one row per web-platform-tests directory: "wpt content-security-policy", "wpt mixed-content", "wpt permissions-policy", "wpt secure-contexts", "wpt upgrade-insecure-requests", and "wpt x-frame-options".
The ported cases are checked and count under the upstream files they came from (`PortedFiles`), keeping the fixtures' names and padded with skips up to each file's counted subtests (`WPTPortedFile.padded`), and every subtest of every other test file of the six directories is skipped (`WPTNotRunYetTests`), so each row measures its whole suite.
"wpt document-policy", "wpt hsts", and "wpt https-upgrades" are counted the same way, with nothing run yet (#928).
"wpt trusted-types" runs every page of `trusted-types/` whole through WPTTestharness, in JavaScriptCore with its Trusted Types bindings (`WPTTrustedTypesPageTests`), its subtests matched to upstream's by name, what it fetches answered from the checkout, and its policies' other checks run as for the `content-security-policy` pages.
The bindings enforce this package's Trusted Types checks over the page's Content Security Policies (`PageTrustedTypes`, through ScriptEngineInterface's `TrustedTypesEnforcement`): those of its `<meta>` elements, looked for at each check and kept once their elements are removed, and of the headers served with it, its directory's and its own `.headers` file, a `.sub.headers` file with wptserve's substitutions applied (`PagePolicies`, from WPTTestharness's `servedHeaders`).
A page's `WebSocket` connections (`PageWebSockets`, through `WebSocketConnecting`, #3280) report the violations `CSPList`'s fetch checks find over the same policies, then fail, since nothing is served: the pages that force a `connect-src` violation with `new WebSocket()` (`trusted-types/support/csp-violations.js`) need only that.
Nothing is served, so the subtests that need a test server, `.sub` substitutions, reports, workers, or `eval()` checks are expected failures.
Selectors are Style's `PageSelectors`, as Fetch's pages have them.
Subtests are counted from scripts read only from the folders `script/bootstrap` fetches (`WPTNotRunYetTests.fetchedFolders`), so a count never depends on folders another package put in the shared suite cache.
A file whose helper lies outside them counts as a lower bound, as if the helper were missing.
"wpt sanitizer-api" runs every page of `sanitizer-api/` the same way (`WPTSanitizerPageTests`, #3198), JavaScriptCore's `Sanitizer` class configured by this package's `SanitizerConfig` (`PageSanitizing`, through ScriptEngineInterface's `HTMLSanitizing`).
Of its pages for navigation, images, and animation, those that fail need the engine: `requestAnimationFrame` (#3932), `ShadowRoot` (#3225), the images `innerHTML` inserts (#3991), and SVG animation.
`setHTML()` and `parseHTML()` parse with this package's configuration as the HTML parser asks it (`ParserSanitizerConfiguration`, from `SanitizerConfig.forParsing`).
Their `fetch()` is answered from the checkout with wptserve's substitutions (WPTTestharness's `CheckoutFetcher`), so the tree-construction pages read their `.sub.dat` cases; the test target's header rules forbid nothing, since it cannot depend on Fetch.
`WPTCSPPageTests` runs the pages of `content-security-policy/` (all its folders but the ones the suites above run, `worker-src/` and `inside-worker/` (#2644), and `unsafe-eval/` and `wasm-unsafe-eval/` (#3689)) the same way, less the ported ones: their nonces hidden when a served header delivers a policy (`PagePolicyDelivery`, through ScriptEngineInterface's `ContentSecurityPolicyDelivery`), and each `script` element checked against the page's policies before it runs (`PageScriptChecks`, through WPTTestharness's `ScriptPolicyChecking`), its violations fired at the document.
Each event handler content attribute is checked as its text is set (`PageHandlerChecks`, through ScriptEngineInterface's `EventHandlerAttributeChecking`, #3688).
Each other request the page's window makes, and each navigation of its iframes, is checked before it is sent (`PageRequestChecks`, through WPTTestharness's `RequestPolicyChecking`, #3883), but its response is not, since `CheckoutFetcher` redirects nothing.
The pages that need a redirect, a handler's response, or a `blob:` URL's run in Fetch against wptserve (`PagesRunInFetch`, #3906), which reports them in the same row: a page is in one package's list only.
Of the pages that need a server and stay here, `reporting/` and `reporting-api/` wait for reports to be sent (#671, #4244), and `object` and `embed` ones for those elements to fetch (#3908).
Each `style` element and attribute is checked as it is set (`PageInlineStyles`, through ScriptEngineInterface's `InlineStyleChecking`, #3970); one the parser set is checked by the policies of the `<meta>` elements before it.
The style a page's scripts read is Style's over the page's tree, less the inline styles blocked (Style's `PageComputedStyle`, which `BlockedInlineStyles` gives an `InlineStylePolicy` after each check); a linked or imported stylesheet is not applied (#2504), and there is no `document.styleSheets` (#3940).
A script's nonce is the cryptographic nonce WPTTestharness hands each check (#3739), the engine's slot where nonce hiding emptied the attribute.
A page in another encoding than UTF-8 does not run until WPTTestharness decodes it by its served charset (#3704).
A violation is fired as an event, with no source file, line, or column, but no report is sent, so the pages that ask the server for one fail.
Each frame's document is checked against policies of its own, those its response's headers deliver or those it inherits (`PageDocumentPolicies`, through WPTTestharness's `DocumentPolicies`, #3904).
Most pages of `inheritance/` still fail: they check images in a frame's markup, which are not fetched yet (#2436), or `blob:` and `data:` documents, which `CheckoutFetcher` does not serve.
Each frame's response is checked against its `frame-ancestors` and `X-Frame-Options` and its container documents' origins (`PagePolicies.allowsFraming`, #3905), and a blocked one loads an empty document with an opaque origin.
The pages of `frame-ancestors/` that expect a block still fail: they tell one by a window of another origin refusing its `location`, which the engine's does not (#4310).
Of a `sandbox` directive's flags only the sandboxed origin counts, so the pages of `navigation/` and `sandbox/` that pass are those that need nothing else blocked in a frame.
A `base` element's URL is checked each time the document's base URL is asked for (`PageBaseURLs`, over HTMLElements' `baseURL(of:isAllowed:)`, #3907), so a blocked one does not count, but it fires no violation.
`javascript:` URLs, `eval()` (#2545), and workers are not checked, so their subtests fail, `unsafe-hashes/`'s `javascript:` URL pages among them.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
