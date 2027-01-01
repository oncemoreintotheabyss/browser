import DOM
import DocumentParser
import ScriptEngineInterface
import Testing

/// Blocks a style whose text mentions `blocked` and whose element has no nonce, with one
/// violation, as `style-src` would.
@MainActor
private final class MarkerStylePolicy: InlineStyleChecking {
  private(set) var applied: [NodeID] = []

  func styleElement(
    _ element: NodeID, text: String, nonce: String, isParserInserted: Bool, in tree: DOMTree
  ) -> InlineBehaviorCheck {
    check(text, isAllowed: !nonce.isEmpty, directive: "style-src-elem")
  }

  func styleAttribute(
    _ element: NodeID, value: String, isParserInserted: Bool, in tree: DOMTree
  ) -> InlineBehaviorCheck {
    check(value, isAllowed: false, directive: "style-src-attr")
  }

  func styleAttributeApplies(_ element: NodeID, in tree: DOMTree) {
    applied.append(element)
  }

  private func check(_ text: String, isAllowed: Bool, directive: String) -> InlineBehaviorCheck {
    guard text.contains("blocked"), !isAllowed else {
      return InlineBehaviorCheck(isBlocked: false)
    }
    let violation = SecurityPolicyViolation(
      effectiveDirective: directive, blockedURI: "inline", sample: text,
      originalPolicy: "style-src 'none'", isReportOnly: false)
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
@Suite struct InlineStyleCheckingTests {
  @Test func aHostCarriesTheChecksThePageGives() throws {
    var tree = DocumentTree()
    let document = tree.parseDocument("<style>.blocked {}</style>")
    let style = try #require(tree.dom.elements(withTagName: "style", in: document).first)
    let policy = MarkerStylePolicy()
    let host = DocumentHost(
      tree: tree, document: document, selectors: NoSelectors(),
      computedStyle: NoComputedStyle(), inlineStyles: policy)
    let checking = try #require(host.inlineStyles)

    let blocked = checking.styleElement(
      style, text: ".blocked {}", nonce: "", isParserInserted: true, in: host.tree.dom)
    let allowed = checking.styleElement(
      style, text: ".blocked {}", nonce: "a", isParserInserted: true, in: host.tree.dom)
    let attribute = checking.styleAttribute(
      style, value: "--blocked: 1", isParserInserted: false, in: host.tree.dom)
    checking.styleAttributeApplies(style, in: host.tree.dom)

    #expect(blocked.isBlocked)
    #expect(blocked.violations.map(\.effectiveDirective) == ["style-src-elem"])
    #expect(allowed == InlineBehaviorCheck(isBlocked: false))
    #expect(attribute.violations.map(\.effectiveDirective) == ["style-src-attr"])
    #expect(policy.applied == [style])
  }

  @Test func withoutOneEveryInlineStyleApplies() {
    let host = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())

    #expect(host.inlineStyles == nil)
  }
}
