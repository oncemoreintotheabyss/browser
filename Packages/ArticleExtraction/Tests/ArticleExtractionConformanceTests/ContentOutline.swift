import DOM
import DocumentParser
import Infra

/// An article's HTML as a list to compare: every element with its attributes, in the order
/// and at the depth it stands, and every text. Text that is only whitespace is left out, and
/// whitespace elsewhere is collapsed.
struct ContentOutline {
  private(set) var lines: [String] = []

  init(html: String) {
    var tree = DocumentTree()
    let document = tree.parseDocument(html)
    guard let body = tree.dom.elements(withTagName: "body", in: document).first else { return }
    let outermost = tree.dom.ancestors(of: body).count
    lines = tree.dom.descendants(of: body).compactMap { node in
      let depth = tree.dom.ancestors(of: node).count - outermost
      return Self.line(for: node, in: tree.dom).map { "\(depth) \($0)" }
    }
  }

  private static func line(for node: NodeID, in dom: DOMTree) -> String? {
    switch dom.kind(of: node) {
    case .element:
      let attributes = dom.attributes(of: node)
        .map { " \($0.localName)=\"\($0.value.strippingAndCollapsingASCIIWhitespace())\"" }
        .sorted()
      return "<\(dom.localName(of: node) ?? "")\(attributes.joined())>"
    case .cdataSection, .text:
      let text = dom.textContent(of: node)?.strippingAndCollapsingASCIIWhitespace() ?? ""
      return text.isEmpty ? nil : text
    case .comment, .document, .documentFragment, .documentType, .processingInstruction:
      return nil
    }
  }
}
