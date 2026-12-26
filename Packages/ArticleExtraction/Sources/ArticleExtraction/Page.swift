import DOM
import DocumentParser
import Infra
import WebURL

/// A page as parsed, while its article is taken out of it.
struct Page {
  var tree: DocumentTree
  let document: NodeID
  let url: WebURL

  /// Parses `html` with scripting off, so that `noscript` holds elements: pages keep images
  /// there that only a script would show otherwise.
  init(html: String, url: WebURL) {
    self.url = url
    tree = DocumentTree()
    document = tree.parseDocument(html, isScriptingEnabled: false)
    tree.dom.setURL(url.serialized, of: document)
  }

  var body: NodeID? {
    tree.dom.elements(withTagName: "body", in: document).first
  }

  /// The language that the page gives `node`: the nearest `lang`.
  ///
  /// https://html.spec.whatwg.org/multipage/dom.html#language
  func language(of node: NodeID) -> String? {
    nearestValue(of: "lang", at: node) { $0.nonEmptyText }
  }

  /// The writing direction that the page gives `node`: the nearest `dir` that is one.
  func direction(of node: NodeID) -> Article.Direction? {
    nearestValue(of: "dir", at: node) { Article.Direction(rawValue: $0.asciiLowercased()) }
  }

  private func nearestValue<Value>(
    of attribute: String, at node: NodeID, reading: (String) -> Value?
  ) -> Value? {
    ([node] + tree.dom.ancestors(of: node)).lazy
      .compactMap { tree.dom.attribute(attribute, of: $0) }
      .compactMap(reading)
      .first
  }
}
