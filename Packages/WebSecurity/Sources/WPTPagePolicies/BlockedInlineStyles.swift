import DOM
import PageStyle
import Style

/// The inline styles that the checks of a page and its frames' documents blocked
/// (`PageInlineStyles`), and the computed style they all share, where those do not apply.
@MainActor
final class BlockedInlineStyles {
  /// The page's computed style, at 800 by 600, by what the checks so far allow.
  let computedStyle = PageComputedStyle(environment: MediaEnvironment(width: 800, height: 600))

  private var checked = CheckedInlineStyles() {
    didSet { computedStyle.policy = checked }
  }

  /// Keeps whether the text of the `style` element `element` is blocked.
  func setSheet(_ element: NodeID, text: String, in tree: DOMTree, isBlocked: Bool) {
    checked.blockedSheets.remove(InlineStyle(element, text: text, in: tree))
    if isBlocked { checked.blockedSheets.insert(InlineStyle(element, text: text, in: tree)) }
  }

  /// Keeps whether the value of the `style` attribute of `element` is blocked.
  func setAttribute(_ element: NodeID, value: String, in tree: DOMTree, isBlocked: Bool) {
    checked.blockedAttributes.remove(InlineStyle(element, text: value, in: tree))
    if isBlocked { checked.blockedAttributes.insert(InlineStyle(element, text: value, in: tree)) }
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
