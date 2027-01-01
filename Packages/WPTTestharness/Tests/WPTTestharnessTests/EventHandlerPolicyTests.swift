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

/// Blocks a handler whose text mentions `blocked`.
@MainActor
private final class MarkerHandlerPolicy: EventHandlerAttributeChecking {
  func eventHandlerAttribute(
    _ element: NodeID, name: String, value: String, in tree: DOMTree
  ) -> InlineBehaviorCheck {
    InlineBehaviorCheck(isBlocked: value.contains("blocked"))
  }
}

@MainActor
@Suite struct EventHandlerPolicyTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  @Test func thePagesHostAsksTheCallersChecks() throws {
    let page = TestharnessPage(
      path: "event-handler-policy.html",
      root: Self.package.appending(path: "Tests/Fixtures/wpt"),
      resources: Self.package.appending(path: "Suites/wpt/resources"))

    let results = try page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      policies: GivenPolicies(eventHandlerAttributes: MarkerHandlerPolicy()))

    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
  }
}
