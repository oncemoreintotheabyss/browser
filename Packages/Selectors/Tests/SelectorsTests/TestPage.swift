import DOM
import DocumentParser
import Foundation
import Selectors

/// A web-platform-tests page parsed into a `DOMTree` by `DocumentParser`,
/// as a browser would before running its scripts, with the selector
/// queries the DOM offers on it.
struct TestPage {
  /// The parsed page, for serializing it.
  let documentTree: DocumentTree
  let document: NodeID

  var tree: DOMTree { documentTree.dom }

  /// Parses the page at `path` in the suite.
  init(path: String, suite: URL) throws {
    let html = try String(contentsOf: suite.appending(path: path), encoding: .utf8)
    var documentTree = DocumentTree()
    document = documentTree.parseDocument(html, isScriptingEnabled: true)
    self.documentTree = documentTree
  }

  /// The document's title, with white space collapsed: what testharness.js
  /// names a `test()` that is given no name.
  var title: String {
    let element = tree.descendants(of: document).first { tree.localName(of: $0) == "title" }
    let text = element.flatMap { tree.textContent(of: $0) } ?? ""
    return text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
  }

  /// The first element child of the document.
  var documentElement: NodeID? {
    tree.children(of: document).first { tree.kind(of: $0) == .element }
  }

  /// The first child of the document element with a local name.
  func child(named localName: String) -> NodeID? {
    documentElement.flatMap { root in
      tree.children(of: root).first { tree.localName(of: $0) == localName }
    }
  }

  /// The selector list `text` as `querySelector()` parses it, or `nil` when
  /// it would throw a `SyntaxError`.
  func selectors(_ text: String) -> SelectorList? {
    SelectorParser().parseSelectorList(text)
  }

  /// `querySelectorAll()` on `root`, an element or the document: its
  /// descendant elements that match, in tree order. An element is its own
  /// scoping root; the document has none, so `:scope` is the root element.
  func elements(matching selectors: SelectorList, in root: NodeID) -> [NodeID] {
    let scope = tree.kind(of: root) == .element ? root : nil
    let matcher = SelectorMatcher(tree: DOMSelectorTree(tree: tree), scope: scope)
    return tree.descendants(of: root).filter {
      tree.kind(of: $0) == .element && matcher.matches(selectors, $0)
    }
  }

  /// `matches()` on an element.
  func element(_ element: NodeID, matches selectors: SelectorList) -> Bool {
    SelectorMatcher(tree: DOMSelectorTree(tree: tree), scope: element).matches(selectors, element)
  }

  /// `closest()` on an element: it or its nearest ancestor element that
  /// matches.
  func closest(_ element: NodeID, matching selectors: SelectorList) -> NodeID? {
    let matcher = SelectorMatcher(tree: DOMSelectorTree(tree: tree), scope: element)
    var candidate: NodeID? = element
    while let node = candidate, tree.kind(of: node) == .element {
      if matcher.matches(selectors, node) { return node }
      candidate = tree.parent(of: node)
    }
    return nil
  }
}
