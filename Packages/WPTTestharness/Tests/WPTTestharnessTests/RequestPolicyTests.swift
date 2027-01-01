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

/// Blocks a request for a URL that ends in `blocked.txt`, with one violation.
@MainActor
private final class MarkerRequestPolicy: RequestPolicyChecking {
  func request(
    _ request: ResourceRequest, document: NodeID, in tree: DOMTree
  ) -> ScriptPolicyCheck {
    guard request.url.hasSuffix("/blocked.txt") else { return ScriptPolicyCheck(isBlocked: false) }
    let violation = SecurityPolicyViolation(
      effectiveDirective: "connect-src", blockedURI: request.url,
      originalPolicy: "connect-src 'self'", isReportOnly: false)
    return ScriptPolicyCheck(isBlocked: true, violations: [violation])
  }
}

@MainActor
@Suite struct RequestPolicyTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  @Test func aBlockedRequestIsANetworkErrorAndIsNotFetched() async throws {
    let root = Self.package.appending(path: "Tests/Fixtures/wpt")
    let fetcher = FixtureFileFetcher(root: root)
    let page = TestharnessPage(
      path: "request-policy.html", root: root,
      resources: Self.package.appending(path: "Suites/wpt/resources"))

    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      headerRules: PermissiveHeaderRules(), urls: FoundationURLs(), encodings: PageEncodings(),
      policies: GivenPolicies(requestPolicy: MarkerRequestPolicy()), fetcher: fetcher)

    #expect(
      results.caseResults.map(\.outcome) == Array(repeating: .pass, count: 6),
      "\(results.caseResults)")
    #expect(!fetcher.requests.contains { $0.url.hasSuffix("/blocked.txt") })
  }
}
