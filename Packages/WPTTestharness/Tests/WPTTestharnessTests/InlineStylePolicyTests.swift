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

/// Blocks a style whose text mentions `blocked`.
@MainActor
private final class MarkerStylePolicy: InlineStyleChecking {
  func styleElement(
    _ element: NodeID, text: String, nonce: String, isParserInserted: Bool, in tree: DOMTree
  ) -> InlineBehaviorCheck {
    InlineBehaviorCheck(isBlocked: text.contains("blocked"))
  }

  func styleAttribute(
    _ element: NodeID, value: String, isParserInserted: Bool, in tree: DOMTree
  ) -> InlineBehaviorCheck {
    InlineBehaviorCheck(isBlocked: value.contains("blocked"))
  }

  func styleAttributeApplies(_ element: NodeID, in tree: DOMTree) {}
}

@MainActor
@Suite struct InlineStylePolicyTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  @Test func thePagesHostAsksTheCallersChecks() throws {
    let page = TestharnessPage(
      path: "inline-style-policy.html",
      root: Self.package.appending(path: "Tests/Fixtures/wpt"),
      resources: Self.package.appending(path: "Suites/wpt/resources"))

    let results = try page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      policies: GivenPolicies(inlineStyles: MarkerStylePolicy()))

    #expect(results.caseResults.map(\.outcome) == [.pass, .pass], "\(results.caseResults)")
  }
}
