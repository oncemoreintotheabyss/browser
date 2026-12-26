import DOM
import DocumentParser
import Infra

/// The words of an article's HTML, in order. A word ends at whitespace, and where an element
/// that is not running text starts or ends, so `<p>one</p><p>two</p>` is two words.
struct ContentWords {
  private(set) var words: [String] = []

  init(html: String) {
    var tree = DocumentTree()
    let document = tree.parseDocument(html)
    guard let body = tree.dom.elements(withTagName: "body", in: document).first else { return }
    var text = ""
    Self.write(body, of: tree.dom, to: &text)
    words = text.split(whereSeparator: \.isWhitespace).map(String.init)
  }

  private static func write(_ node: NodeID, of dom: DOMTree, to text: inout String) {
    if dom.kind(of: node).isText { text += dom.textContent(of: node) ?? "" }
    guard dom.kind(of: node) == .element, let name = dom.localName(of: node) else { return }
    if ["script", "style", "template"].contains(name) { return }
    let isPhrasing = phrasingElements.contains(name)
    if !isPhrasing { text += " " }
    for child in dom.children(of: node) { write(child, of: dom, to: &text) }
    if !isPhrasing { text += " " }
  }

  /// HTML's phrasing content that stands inside a line of text. `br` ends one.
  ///
  /// https://html.spec.whatwg.org/multipage/dom.html#phrasing-content-2
  private static let phrasingElements: Set<String> = [
    "a", "abbr", "b", "bdi", "bdo", "cite", "code", "data", "del", "dfn", "em", "font", "i",
    "ins", "kbd", "mark", "q", "s", "samp", "small", "span", "strong", "sub", "sup", "time",
    "u", "var", "wbr",
  ]
}
