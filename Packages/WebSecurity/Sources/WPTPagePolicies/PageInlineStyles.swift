import DOM
import ScriptEngineInterface
import WebSecurity

/// This package's Content Security Policy checks of a document's inline styles (`CSPList`), as
/// a page run through `WPTTestharness` asks for them as each is set, over the document's
/// policies (`PagePolicies`): "should element's inline behavior be blocked" for a `style`
/// element and for a `style` attribute. What it blocked does not apply in the page's computed
/// style.
@MainActor
final class PageInlineStyles: InlineStyleChecking {
  private let policies: PagePolicies
  private let blocked: BlockedInlineStyles

  /// Checks over `policies`, which keep what they block in `blocked`.
  init(policies: PagePolicies, blocked: BlockedInlineStyles) {
    self.policies = policies
    self.blocked = blocked
  }

  func styleElement(
    _ element: NodeID, text: String, nonce: String, isParserInserted: Bool, in tree: DOMTree
  ) -> InlineBehaviorCheck {
    let result = list(of: element, in: tree, isParserInserted: isParserInserted)
      .shouldBlockInline(
        inline(element, nonce: nonce, in: tree), type: .style, source: text)
    blocked.setSheet(element, text: text, in: tree, isBlocked: result.isBlocked)
    return Self.check(result)
  }

  func styleAttribute(
    _ element: NodeID, value: String, isParserInserted: Bool, in tree: DOMTree
  ) -> InlineBehaviorCheck {
    let result = list(of: element, in: tree, isParserInserted: isParserInserted)
      .shouldBlockInline(
        inline(element, nonce: "", in: tree), type: .styleAttribute, source: value)
    blocked.setAttribute(element, value: value, in: tree, isBlocked: result.isBlocked)
    return Self.check(result)
  }

  func styleAttributeApplies(_ element: NodeID, in tree: DOMTree) {
    let value = tree.attribute("style", of: element) ?? ""
    blocked.setAttribute(element, value: value, in: tree, isBlocked: false)
  }

  private func list(of element: NodeID, in tree: DOMTree, isParserInserted: Bool) -> CSPList {
    policies.list(
      of: tree.nodeDocument(of: element), in: tree,
      forParserInserted: isParserInserted ? element : nil)
  }

  private func inline(_ element: NodeID, nonce: String, in tree: DOMTree) -> CSPInlineElement {
    let attributes = tree.attributes(of: element).map {
      CSPInlineElement.Attribute(name: $0.localName, value: $0.value)
    }
    return CSPInlineElement(isScript: false, attributes: attributes, nonce: nonce)
  }

  private static func check(_ result: CSPCheckResult) -> InlineBehaviorCheck {
    InlineBehaviorCheck(
      isBlocked: result.isBlocked, violations: result.violations.map(PageScriptChecks.violation))
  }
}
