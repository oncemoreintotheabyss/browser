import DOM
import Infra
import StyleOutput

/// The margins quirks mode takes away from paragraphs, headings, and lists
/// at the edges of the page and of table cells, where old pages expect no
/// gap. No selector can say "the first, apart from comments and white
/// space", so these are not in ``QuirksModeStylesheet``.
///
/// [HTML Standard, section 15.3.9](https://html.spec.whatwg.org/multipage/rendering.html#margin-collapsing-quirks)
enum MarginQuirks {
  /// The section's "elements with default margins".
  private static let withDefaultMargins: Set<String> = [
    "blockquote", "dir", "dl", "h1", "h2", "h3", "h4", "h5", "h6", "listing", "menu", "ol", "p",
    "plaintext", "pre", "ul", "xmp",
  ]

  /// The margins of `element` that are zero, as declarations that win over
  /// the rest of the user-agent rules.
  static func declarations(of element: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    guard let name = htmlName(of: element, in: dom), withDefaultMargins.contains(name),
      let parent = dom.parent(of: element).flatMap({ htmlName(of: $0, in: dom) }),
      ["body", "td", "th"].contains(parent),
      dom.mode(of: dom.nodeDocument(of: element)) == .quirks
    else { return [] }
    var start = false
    var end = false
    if !hasSubstantialSibling(element, in: dom, next: dom.previousSibling) {
      start = true
      end = isBlank(element, in: dom)
    }
    if parent != "body", !hasSubstantialSibling(element, in: dom, next: dom.nextSibling) {
      start = start || isBlank(element, in: dom)
      end = end || name == "p"
    }
    return (start ? [zero(.blockStart)] : []) + (end ? [zero(.blockEnd)] : [])
  }

  /// Whether a sibling of `element` is substantial, going from one to the
  /// next with `next`.
  private static func hasSubstantialSibling(
    _ element: NodeID, in dom: DOMTree, next: @escaping (NodeID) -> NodeID?
  ) -> Bool {
    sequence(first: element, next: next).dropFirst().contains { isSubstantial($0, in: dom) }
  }

  /// "A node is substantial if it is a text node that is not inter-element
  /// whitespace, or if it is an element node."
  private static func isSubstantial(_ node: NodeID, in dom: DOMTree) -> Bool {
    switch dom.kind(of: node) {
    case .element: true
    case .cdataSection, .text:
      dom.data(of: node)?.unicodeScalars.allSatisfy(\.isASCIIWhitespace) == false
    default: false
    }
  }

  /// "A node is blank if it is an element that contains no substantial
  /// nodes."
  private static func isBlank(_ element: NodeID, in dom: DOMTree) -> Bool {
    !dom.children(of: element).contains { isSubstantial($0, in: dom) }
  }

  private static func htmlName(of node: NodeID, in dom: DOMTree) -> String? {
    dom.namespaceURI(of: node) == .htmlNamespace ? dom.localName(of: node) : nil
  }

  private static func zero(_ side: LogicalSide) -> CascadeDeclaration {
    CascadeDeclaration(
      PropertyDeclaration(
        property: .logical(.margin(side)),
        value: .specified(.length(SpecifiedLength(0, .pixels)))),
      isImportant: false)
  }
}
