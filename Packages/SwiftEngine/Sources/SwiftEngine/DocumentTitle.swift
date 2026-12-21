import DOM
import Infra

/// The title of an HTML document, as `document.title` reads it.
///
/// https://html.spec.whatwg.org/multipage/dom.html#document.title
struct DocumentTitle {
  let tree: DOMTree
  let document: NodeID

  /// The first `title` element's child text content, with ASCII white space
  /// stripped and collapsed; empty when there is no `title` element. SVG
  /// documents' `title` is not looked for: only HTML is loaded.
  var text: String {
    guard let title = titleElement else { return "" }
    let content = tree.children(of: title).compactMap { child in
      tree.kind(of: child) == .text ? tree.data(of: child) : nil
    }
    return Self.strippingAndCollapsingASCIIWhiteSpace(content.joined())
  }

  /// "The title element of a document is the first title element in the
  /// document (in tree order), if there is one, or null otherwise."
  private var titleElement: NodeID? {
    tree.descendants(of: document).first { node in
      tree.localName(of: node) == "title" && tree.namespaceURI(of: node) == .htmlNamespace
    }
  }

  /// https://infra.spec.whatwg.org/#strip-and-collapse-ascii-whitespace
  private static func strippingAndCollapsingASCIIWhiteSpace(_ text: String) -> String {
    let asciiWhiteSpace: Set<Character> = ["\t", "\n", "\u{0C}", "\r", " "]
    return text.split(whereSeparator: { asciiWhiteSpace.contains($0) }).joined(separator: " ")
  }
}
