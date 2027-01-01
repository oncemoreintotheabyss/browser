import DOM
import PageStyle
import ScriptEngineInterface
import Style
import WebSecurity

/// This package's Content Security Policy checks of a page's inline styles (`CSPList`), as a
/// page run through `WPTTestharness` asks for them as each is set, over the page's policies
/// (`PagePolicies`): "should element's inline behavior be blocked" for a `style` element and
/// for a `style` attribute. What it blocked does not apply in the page's computed style.
@MainActor
final class PageInlineStyles: InlineStyleChecking {
  private let policies: PagePolicies
  private var checked = CheckedInlineStyles() {
    didSet { computedStyle.policy = checked }
  }

  /// The page's computed style, at 800 by 600, by what the checks so far allow.
  let computedStyle = PageComputedStyle(environment: MediaEnvironment(width: 800, height: 600))

  /// The policies of the headers the server sends with the page.
  init(servedHeaders: [HeaderEntry]) {
    policies = PagePolicies(servedHeaders: servedHeaders)
  }

  func styleElement(
    _ element: NodeID, text: String, nonce: String, isParserInserted: Bool, in tree: DOMTree
  ) -> InlineBehaviorCheck {
    let style = InlineStyle(element, text: text, in: tree)
    let list = policies.list(
      of: tree.nodeDocument(of: element), in: tree,
      forParserInserted: isParserInserted ? element : nil)
    let result = check(style, type: .style, nonce: nonce, by: list, in: tree)
    checked.blockedSheets.remove(style)
    if result.isBlocked { checked.blockedSheets.insert(style) }
    return result
  }

  func styleAttribute(
    _ element: NodeID, value: String, isParserInserted: Bool, in tree: DOMTree
  ) -> InlineBehaviorCheck {
    let style = InlineStyle(element, text: value, in: tree)
    let list = policies.list(
      of: tree.nodeDocument(of: element), in: tree,
      forParserInserted: isParserInserted ? element : nil)
    let result = check(style, type: .styleAttribute, nonce: "", by: list, in: tree)
    checked.blockedAttributes.remove(style)
    if result.isBlocked { checked.blockedAttributes.insert(style) }
    return result
  }

  func styleAttributeApplies(_ element: NodeID, in tree: DOMTree) {
    let value = tree.attribute("style", of: element) ?? ""
    checked.blockedAttributes.remove(InlineStyle(element, text: value, in: tree))
  }

  private func check(
    _ style: InlineStyle, type: CSPInlineType, nonce: String, by list: CSPList,
    in tree: DOMTree
  ) -> InlineBehaviorCheck {
    let attributes = tree.attributes(of: style.element).map {
      CSPInlineElement.Attribute(name: $0.localName, value: $0.value)
    }
    let inline = CSPInlineElement(isScript: false, attributes: attributes, nonce: nonce)
    let result = list.shouldBlockInline(inline, type: type, source: style.text)
    return InlineBehaviorCheck(
      isBlocked: result.isBlocked, violations: result.violations.map(PageScriptChecks.violation))
  }
}

/// A `style` element's text or a `style` attribute's value. A page's frames have trees of
/// their own, whose elements may have the same IDs, so the document's URL tells them apart.
private struct InlineStyle: Hashable, Sendable {
  var documentURL: String
  var element: NodeID
  var text: String

  init(_ element: NodeID, text: String, in tree: DOMTree) {
    documentURL = tree.url(of: tree.nodeDocument(of: element))
    self.element = element
    self.text = text
  }
}

/// Every inline style but those a check blocked.
private struct CheckedInlineStyles: InlineStylePolicy {
  var blockedSheets: Set<InlineStyle> = []
  var blockedAttributes: Set<InlineStyle> = []

  func allowsStyleElement(_ element: NodeID, text: String, in tree: DOMTree) -> Bool {
    !blockedSheets.contains(InlineStyle(element, text: text, in: tree))
  }

  func allowsStyleAttribute(_ element: NodeID, value: String, in tree: DOMTree) -> Bool {
    !blockedAttributes.contains(InlineStyle(element, text: value, in: tree))
  }
}
