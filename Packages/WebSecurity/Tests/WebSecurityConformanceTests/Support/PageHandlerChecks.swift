import DOM
import ScriptEngineInterface
import WebSecurity

/// This package's Content Security Policy check of a page's event handler content attributes
/// (`CSPList`), as a page run through `WPTTestharness` asks for it, over the page's policies
/// (`PagePolicies`): "should element's inline behavior be blocked" for a script attribute.
@MainActor
final class PageHandlerChecks: EventHandlerAttributeChecking {
  private let policies: PagePolicies

  /// The policies of the headers the server sends with the page.
  init(servedHeaders: [HeaderEntry]) {
    policies = PagePolicies(servedHeaders: servedHeaders)
  }

  func eventHandlerAttribute(
    _ element: NodeID, name: String, value: String, in tree: DOMTree
  ) -> InlineBehaviorCheck {
    let attributes = tree.attributes(of: element).map {
      CSPInlineElement.Attribute(name: $0.localName, value: $0.value)
    }
    let inline = CSPInlineElement(isScript: false, attributes: attributes)
    let list = policies.list(of: tree.nodeDocument(of: element), in: tree)
    let result = list.shouldBlockInline(inline, type: .scriptAttribute, source: value)
    return InlineBehaviorCheck(
      isBlocked: result.isBlocked, violations: result.violations.map(PageScriptChecks.violation))
  }
}
