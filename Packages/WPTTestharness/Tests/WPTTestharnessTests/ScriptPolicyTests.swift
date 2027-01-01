import DOM
import DocumentParser
import Foundation
import JavaScriptCoreEngine
import ScriptEngineInterface
import Testing
import WPTTestharness

/// Selectors that never parse: the fixture page does not use them.
private struct NoSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    throw .syntax
  }
}

/// Computed style with no properties.
private struct NoComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}

/// Blocks an inline script whose text starts with `/* block */` and a request for a URL that
/// names `blocked-script.js`, and keeps what it was asked.
@MainActor
final class MarkerScriptPolicy: ScriptPolicyChecking {
  private(set) var requests: [(url: String, isParserInserted: Bool)] = []
  private(set) var blockedInline: [(text: String, isParserInserted: Bool)] = []
  private(set) var nonces: [String] = []

  func inlineScript(
    _ element: NodeID, text: String, nonce: String, isParserInserted: Bool, in tree: DOMTree
  ) -> ScriptPolicyCheck {
    if !nonce.isEmpty { nonces.append(nonce) }
    let isBlocked = text.hasPrefix("/* block */")
    if isBlocked { blockedInline.append((text, isParserInserted)) }
    return Self.check(isBlocked: isBlocked, blockedURI: "inline")
  }

  func scriptRequest(
    _ request: ResourceRequest, element: NodeID, nonce: String, isParserInserted: Bool,
    in tree: DOMTree
  ) -> ScriptPolicyCheck {
    if !nonce.isEmpty { nonces.append(nonce) }
    requests.append((request.url, isParserInserted))
    let isBlocked = request.url.hasSuffix("/blocked-script.js")
    return Self.check(isBlocked: isBlocked, blockedURI: request.url)
  }

  /// A blocked script's check carries one violation of `script-src`.
  private static func check(isBlocked: Bool, blockedURI: String) -> ScriptPolicyCheck {
    guard isBlocked else { return ScriptPolicyCheck(isBlocked: false) }
    let violation = SecurityPolicyViolation(
      effectiveDirective: "script-src-elem", blockedURI: blockedURI,
      originalPolicy: "script-src 'self'", isReportOnly: false)
    return ScriptPolicyCheck(isBlocked: true, violations: [violation])
  }
}

@MainActor
@Suite struct ScriptPolicyTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  private let page = TestharnessPage(
    path: "script-policy.html", root: Self.package.appending(path: "Tests/Fixtures/wpt"),
    resources: Self.package.appending(path: "Suites/wpt/resources"))

  @Test func theScriptsThePolicyBlocksDoNotRun() throws {
    let policy = MarkerScriptPolicy()
    let results = try page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urls: FoundationURLs(), policies: GivenPolicies(scriptPolicy: policy))

    #expect(results.harnessStatus == .completed)
    #expect(
      results.caseResults.map(\.outcome) == Array(repeating: .pass, count: 5),
      "\(results.caseResults)")
  }

  @Test func aScriptRunsTheTextTheDefaultTrustedTypesPolicyGives() throws {
    let page = TestharnessPage(
      path: "trusted-script-text.html", root: Self.package.appending(path: "Tests/Fixtures/wpt"),
      resources: Self.package.appending(path: "Suites/wpt/resources"))
    let results = try page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urls: FoundationURLs(),
      policies: GivenPolicies(
        scriptPolicy: MarkerScriptPolicy(), trustedTypes: EveryScriptTrusted()))

    #expect(
      results.caseResults.map(\.outcome) == Array(repeating: .pass, count: 3),
      "\(results.caseResults)")
  }

  @Test func aBlockedScriptIsNotFetched() async throws {
    let fetcher = FixtureFileFetcher(root: Self.package.appending(path: "Tests/Fixtures/wpt"))
    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urls: FoundationURLs(), encodings: PageEncodings(),
      policies: GivenPolicies(scriptPolicy: MarkerScriptPolicy()), fetcher: fetcher)

    #expect(
      results.caseResults.map(\.outcome) == Array(repeating: .pass, count: 5),
      "\(results.caseResults)")
    #expect(!fetcher.requests.contains { $0.url.hasSuffix("/blocked-script.js") })
  }

  @Test func theParsersRequestsAreCheckedAsParserInsertedAndAScriptsAsNot() throws {
    let policy = MarkerScriptPolicy()
    _ = try page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urls: FoundationURLs(), policies: GivenPolicies(scriptPolicy: policy))

    let origin = "http://web-platform.test:8000"
    #expect(
      policy.requests.map { "\($0.url) \($0.isParserInserted)" } == [
        "\(origin)/resources/testharness.js true",
        "\(origin)/resources/testharnessreport.js true",
        "\(origin)/support/blocked-script.js true",
        "\(origin)/support/allowed-script.js true",
        "\(origin)/support/blocked-script.js false",
      ])
    #expect(policy.blockedInline.map(\.isParserInserted) == [true, false])
  }
}
