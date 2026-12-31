import Foundation
import Testing
import WebURL

@testable import WebSecurity

@Suite struct CSPChecksTests {
  static func url(_ text: String) -> WebURL { WebURL(text)! }

  static func list(_ header: String, reportOnly: String? = nil, at document: String) -> CSPList {
    CSPList(
      contentSecurityPolicy: [header],
      contentSecurityPolicyReportOnly: reportOnly.map { [$0] } ?? [],
      responseURL: url(document)
    )
  }

  @Test func selfAllowsSecureUpgradesOnTheSamePortOnly() {
    let origin = Self.url("http://a.example/").origin
    let matches = { (text: String) in
      CSPURLMatching.matches(Self.url(text), .keyword(.self), origin: origin, redirectCount: 0)
    }
    #expect(matches("http://a.example/x"))
    #expect(matches("https://a.example/x"))
    #expect(matches("wss://a.example/x"))
    #expect(matches("ws://a.example/x"))
    #expect(!matches("https://a.example:8443/x"))
    #expect(!matches("http://b.example/x"))
    #expect(!matches("blob:http://a.example/uuid"))
  }

  @Test func schemelessHostSourcesFollowTheDocumentsScheme() {
    let origin = Self.url("http://a.example/").origin
    let source = CSPSourceExpression.host(CSPHostSource(host: "cdn.example"))
    let matches = { (text: String) in
      CSPURLMatching.matches(Self.url(text), source, origin: origin, redirectCount: 0)
    }
    #expect(matches("http://cdn.example/a.js"))
    #expect(matches("https://cdn.example/a.js"))
    #expect(!matches("ftp://cdn.example/a.js"))
  }

  @Test func pathsAreIgnoredAfterARedirect() {
    let origin = Self.url("https://a.example/").origin
    let source = CSPSourceExpression.host(CSPHostSource(host: "cdn.example", path: "/lib/a.js"))
    let other = Self.url("https://cdn.example/other.js")
    #expect(!CSPURLMatching.matches(other, source, origin: origin, redirectCount: 0))
    #expect(CSPURLMatching.matches(other, source, origin: origin, redirectCount: 1))
    #expect(CSPURLMatching.pathPartMatches("/lib/", "/lib/a.js"))
    #expect(CSPURLMatching.pathPartMatches("/l%69b/a.js", "/lib/a.js"))
    #expect(!CSPURLMatching.pathPartMatches("/lib", "/lib/a.js"))
  }

  /// Integrity metadata is parsed as Fetch parses it, so an expression with a malformed value
  /// is not a hash the list must name.
  @Test func anIntegrityExpressionWithAMalformedValueIsNotMatched() {
    let list: [CSPSourceExpression] = [.hash(.sha256, "abcd")]
    #expect(CSPMetadataMatching.integrityMatches("sha256-abcd", list))
    #expect(CSPMetadataMatching.integrityMatches("sha256-abcd sha384-...", list))
    #expect(!CSPMetadataMatching.integrityMatches("sha256-abcd sha384-abcd", list))
    #expect(!CSPMetadataMatching.integrityMatches("sha256-...", list))
  }

  @Test func reportOnlyPoliciesReportWithoutBlocking() throws {
    let list = Self.list("img-src *", reportOnly: "img-src 'none'", at: "https://a.example/")
    let request = CSPRequest(url: Self.url("https://b.example/i.png"), destination: .image)
    #expect(list.shouldBlock(request) == .allowed)
    let violations = list.reportViolations(for: request)
    #expect(violations.map(\.effectiveDirective) == ["img-src"])
    #expect(violations.map(\.disposition) == [.report])
  }

  @Test func aFrameAtAnotherOriginIsReportedByItsOriginAlone() throws {
    let list = Self.list("frame-src 'none'; img-src 'none'", at: "https://a.example/")
    let blocked = { (text: String, destination: RequestDestination) throws -> String in
      let request = CSPRequest(url: Self.url(text), destination: destination)
      let violation = try #require(list.shouldBlock(request).violations.first)
      return CSPViolationReport.blockedURI(violation.resource)
    }
    #expect(try blocked("https://b.example:8443/x?y", .iframe) == "https://b.example:8443")
    #expect(try blocked("https://a.example/x?y", .iframe) == "https://a.example/x?y")
    #expect(try blocked("data:text/html,x", .iframe) == "data")
    #expect(try blocked("https://b.example/x.png", .image) == "https://b.example/x.png")
  }

  @Test func responsesAreCheckedAtTheirFinalURL() {
    let list = Self.list("img-src https://a.example", at: "https://a.example/")
    let request = CSPRequest(url: Self.url("https://a.example/i.png"), destination: .image)
    #expect(!list.shouldBlock(request).isBlocked)
    let result = list.shouldBlock(responseAt: Self.url("https://b.example/i.png"), to: request)
    #expect(result.isBlocked)
    #expect(result.violations.first?.resource == .url(Self.url("https://a.example/i.png")))
  }

  @Test func resourceHintsAreBlockedOnlyWhenNoFetchDirectiveAllowsThem() {
    let list = Self.list(
      "default-src 'none'; img-src https://cdn.example", at: "https://a.example/")
    let hint = { (text: String) in
      CSPRequest(url: Self.url(text), destination: .none, initiator: .prefetch)
    }
    #expect(!list.shouldBlock(hint("https://cdn.example/x")).isBlocked)
    let blocked = list.shouldBlock(hint("https://other.example/x"))
    #expect(blocked.isBlocked)
    #expect(blocked.violations.first?.effectiveDirective == "default-src")
  }

  /// web-platform-tests `content-security-policy/frame-ancestors/`: the `frame-ancestors-*`
  /// files, with each ancestor's origin written out.
  @Test func frameAncestorsChecksEveryAncestor() {
    let page = "https://a.example/framed.html"
    let sameOrigin = Self.url("https://a.example/").origin
    let crossOrigin = Self.url("https://b.example/").origin
    let check = { (policy: String, ancestors: [WebURL.Origin]) in
      Self.list(policy, at: page)
        .shouldBlockNavigationResponse(at: Self.url(page), ancestorOrigins: ancestors).isBlocked
    }
    #expect(check("frame-ancestors 'none'", [sameOrigin]))  // frame-ancestors-none-block
    #expect(!check("frame-ancestors 'self'", [sameOrigin]))  // frame-ancestors-self-allow
    #expect(check("frame-ancestors 'self'", [crossOrigin]))  // frame-ancestors-self-block
    #expect(!check("frame-ancestors *", [crossOrigin]))  // star-allow-crossorigin
    // nested-same-in-cross-self-block: the top is cross-origin.
    #expect(check("frame-ancestors 'self'", [sameOrigin, crossOrigin]))
    // nested-cross-in-same-url-allow
    #expect(
      !check("frame-ancestors https://b.example https://a.example", [crossOrigin, sameOrigin]))
    #expect(check("frame-ancestors *", [.opaque]))  // nested-cross-in-sandboxed-cross-url-block
    #expect(!check("frame-ancestors 'none'", []))  // not a child navigable
    #expect(!check("default-src 'none'", [crossOrigin]))  // no fallback to default-src
  }

  @Test func formActionAppliesToFormSubmissionsOnly() {
    let list = Self.list("form-action 'self'", at: "https://a.example/")
    let request = CSPRequest(url: Self.url("https://b.example/submit"), destination: .document)
    #expect(list.shouldBlockNavigation(request, isFormSubmission: true).isBlocked)
    #expect(!list.shouldBlockNavigation(request, isFormSubmission: false).isBlocked)
  }

  @Test func evalAndWasmFollowScriptSrcThenDefaultSrc() {
    let strict = Self.list("default-src 'self'", at: "https://a.example/")
    let eval = strict.shouldBlockStringCompilation(source: "1 + 1")
    #expect(eval.isBlocked)
    #expect(eval.violations.first?.resource == .eval)
    #expect(strict.shouldBlockWasmCompilation().isBlocked)
    let wasm = Self.list(
      "default-src 'self'; script-src 'wasm-unsafe-eval'", at: "https://a.example/")
    #expect(wasm.shouldBlockStringCompilation(source: "1").isBlocked)
    #expect(!wasm.shouldBlockWasmCompilation().isBlocked)
    let unsafe = Self.list("script-src 'unsafe-eval'", at: "https://a.example/")
    #expect(!unsafe.shouldBlockStringCompilation(source: "1").isBlocked)
  }

  @Test func baseURIAndWebRTC() {
    let list = Self.list("base-uri 'self'; webrtc 'block'", at: "https://a.example/")
    #expect(!list.shouldBlockBase(Self.url("https://a.example/base/")).isBlocked)
    #expect(list.shouldBlockBase(Self.url("https://b.example/")).isBlocked)
    #expect(list.shouldBlockRTCConnection)
    #expect(!Self.list("webrtc 'allow'", at: "https://a.example/").shouldBlockRTCConnection)
  }

  @Test func reportSampleKeepsTheFirstFortyCharacters() throws {
    let list = Self.list("script-src 'report-sample'", at: "https://a.example/")
    let source = String(repeating: "x", count: 50)
    let result = list.shouldBlockInline(
      CSPInlineElement(isScript: true), type: .script, source: source)
    let violation = try #require(result.violations.first)
    #expect(violation.sample.count == 40)
    #expect(violation.effectiveDirective == "script-src-elem")
  }

  @Test func violationReportsStripURLsAndChooseEndpoints() throws {
    let list = Self.list("img-src 'none'; report-uri /csp /other", at: "https://a.example/")
    let request = CSPRequest(url: Self.url("https://u:p@b.example/i.png#f"), destination: .image)
    var violation = try #require(list.shouldBlock(request).violations.first)
    violation.url = Self.url("https://a.example/page#top")
    let report = CSPViolationReport(violation)
    #expect(report.blockedURL == "https://b.example/i.png")
    #expect(report.documentURL == "https://a.example/page")
    #expect(report.originalPolicy == "img-src 'none'; report-uri /csp /other")
    #expect(
      violation.reportURIEndpoints.map(\.serialized) == [
        "https://a.example/csp", "https://a.example/other",
      ])
    let json =
      try JSONSerialization.jsonObject(with: report.deprecatedSerialization) as? [String: Any]
    let body = try #require(json?["csp-report"] as? [String: Any])
    #expect(body["violated-directive"] as? String == "img-src")
    #expect(CSPViolationReport.stripped(Self.url("data:text/plain,x")) == "data")
  }

  @Test func deprecatedSerializationKeepsTheSpecificationsKeyOrder() throws {
    let list = Self.list("img-src 'none'; report-uri /csp", at: "https://a.example/")
    let request = CSPRequest(url: Self.url("https://b.example/i.png"), destination: .image)
    var violation = try #require(list.shouldBlock(request).violations.first)
    violation.url = Self.url("https://a.example/page")
    let report = CSPViolationReport(violation)
    let text = String(decoding: report.deprecatedSerialization, as: UTF8.self)
    let expectedStart =
      #"{"csp-report":{"document-uri":"https://a.example/page","referrer":"","#
      + #""blocked-uri":"https://b.example/i.png","effective-directive":"img-src","#
      + #""violated-directive":"img-src","original-policy":"img-src 'none'; report-uri /csp","#
      + #""disposition":"enforce","status-code":"#
    #expect(text.hasPrefix(expectedStart), "\(text)")
  }
}
