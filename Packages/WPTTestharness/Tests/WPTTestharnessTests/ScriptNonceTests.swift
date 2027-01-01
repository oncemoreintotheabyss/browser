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

/// Says every document's policy came in a header, so the engine hides nonces.
@MainActor
private final class HeaderDelivery: ContentSecurityPolicyDelivery {
  func hasHeaderDeliveredPolicy(document: NodeID, in tree: DOMTree) -> Bool { true }
}

@MainActor
@Suite struct ScriptNonceTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  @Test func aScriptsCheckIsGivenTheNonceHidingEmptiedItsAttributeOf() throws {
    let page = TestharnessPage(
      path: "script-nonces.html", root: Self.package.appending(path: "Tests/Fixtures/wpt"),
      resources: Self.package.appending(path: "Suites/wpt/resources"))
    let policy = MarkerScriptPolicy()

    let results = try page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urls: FoundationURLs(),
      policies: GivenPolicies(scriptPolicy: policy, policyDelivery: HeaderDelivery()))

    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
    #expect(policy.nonces == ["inserted-nonce"])
  }
}
