import DOM
import DocumentParser
import ScriptEngineInterface
import Testing

/// Blocks a handler whose text is `blocked()`, with one violation, as a policy with
/// `script-src-attr 'none'` and an exception would.
@MainActor
private final class MarkerHandlerPolicy: EventHandlerAttributeChecking {
  func eventHandlerAttribute(
    _ element: NodeID, name: String, value: String, in tree: DOMTree
  ) -> InlineBehaviorCheck {
    guard value == "blocked()" else { return InlineBehaviorCheck(isBlocked: false) }
    let violation = SecurityPolicyViolation(
      effectiveDirective: "script-src-attr", blockedURI: "inline", sample: value,
      originalPolicy: "script-src-attr 'none'", isReportOnly: false)
    return InlineBehaviorCheck(isBlocked: true, violations: [violation])
  }
}

/// Selectors that never parse: these tests do not match anything.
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

@MainActor
@Suite struct EventHandlerAttributeCheckingTests {
  @Test func aHostCarriesTheChecksThePageGives() throws {
    var tree = DocumentTree()
    let document = tree.parseDocument("<div onclick=blocked()></div>")
    let div = try #require(tree.dom.elements(withTagName: "div", in: document).first)
    let host = DocumentHost(
      tree: tree, document: document, selectors: NoSelectors(),
      computedStyle: NoComputedStyle(), eventHandlerAttributes: MarkerHandlerPolicy())

    let blocked = host.eventHandlerAttributes?.eventHandlerAttribute(
      div, name: "onclick", value: "blocked()", in: host.tree.dom)
    let allowed = host.eventHandlerAttributes?.eventHandlerAttribute(
      div, name: "onclick", value: "allowed()", in: host.tree.dom)

    #expect(blocked?.isBlocked == true)
    #expect(blocked?.violations.map(\.effectiveDirective) == ["script-src-attr"])
    #expect(allowed == InlineBehaviorCheck(isBlocked: false))
  }

  @Test func withoutOneEveryHandlerRuns() {
    let host = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())

    #expect(host.eventHandlerAttributes == nil)
  }
}
