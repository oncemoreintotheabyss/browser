import DOM
import DocumentParser
import Infra
import WebURL

/// A page as parsed, while its article is taken out of it.
struct Page {
  var tree: DocumentTree
  let document: NodeID

  /// Parses `html` with scripting off, so that `noscript` holds elements: pages keep images
  /// there that only a script would show otherwise.
  init(html: String, url: WebURL) {
    tree = DocumentTree()
    document = tree.parseDocument(html, isScriptingEnabled: false)
    tree.dom.setURL(url.serialized, of: document)
  }

  /// The `lang` of the document element.
  var language: String? {
    root.flatMap { tree.dom.attribute("lang", of: $0) }?.nonEmptyText
  }

  /// The `dir` of the body, or else of the document element.
  var direction: Article.Direction? {
    let elements = [body, root].compactMap(\.self)
    return elements.lazy
      .compactMap { tree.dom.attribute("dir", of: $0) }
      .compactMap { Article.Direction(rawValue: $0.asciiLowercased()) }
      .first
  }

  private var root: NodeID? {
    tree.dom.children(of: document).first { tree.dom.kind(of: $0) == .element }
  }

  private var body: NodeID? {
    tree.dom.elements(withTagName: "body", in: document).first
  }
}
