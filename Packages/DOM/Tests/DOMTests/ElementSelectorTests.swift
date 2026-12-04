import Testing

@testable import DOM

/// A selector that matches elements by local name; `:scope` matches only the
/// scoping root, and `:has(> :scope)` only its parent. It stands in for a
/// parsed selector list from the Selectors package, which DOM does not depend
/// on: the one fake this package keeps.
struct LocalNameSelector: ElementSelector {
  let localName: String

  func matches(_ element: NodeID, scopingRoot: NodeID, in tree: DOMTree) -> Bool {
    switch localName {
    case ":scope": element == scopingRoot
    case ":has(> :scope)": tree.parent(of: scopingRoot) == element
    default: tree.localName(of: element) == localName
    }
  }
}

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/Element-closest.html and Element-matches.js, for what the tree
// decides: which elements are tried, in what order, and with which scoping
// root. Parsing and matching the selectors themselves is the Selectors
// package's, through the bindings.
@Suite struct ElementSelectorTests {
  var tree = DOMTree()
  let fixture: HTMLDocumentFixture
  let section: NodeID
  let paragraph: NodeID
  let text: NodeID

  init() throws {
    fixture = try HTMLDocumentFixture(in: &tree)
    section = try tree.createElement("section", in: fixture.document)
    paragraph = try tree.createElement("p", in: fixture.document)
    text = tree.createTextNode("text", in: fixture.document)
    try tree.append(section, to: fixture.body)
    try tree.append(paragraph, to: section)
    try tree.append(text, to: paragraph)
  }

  // Element-closest.html: the element itself is tried first ("p"), then its
  // ancestors ("section", "body", "html"), and nothing past the document
  // element.
  @Test func closestTriesTheElementThenItsAncestors() {
    #expect(tree.closest(paragraph, matching: LocalNameSelector(localName: "p")) == paragraph)
    #expect(tree.closest(paragraph, matching: LocalNameSelector(localName: "section")) == section)
    #expect(
      tree.closest(paragraph, matching: LocalNameSelector(localName: "html"))
        == fixture.documentElement)
    #expect(tree.closest(paragraph, matching: LocalNameSelector(localName: "div")) == nil)
  }

  // Element-closest.html: ":scope" and ":has(> :scope)" with context node
  // "test4": the scoping root is the element closest() was called on, while
  // its ancestors are tried.
  @Test func closestScopesToTheElement() {
    #expect(tree.closest(paragraph, matching: LocalNameSelector(localName: ":scope")) == paragraph)
    let parentOfScope = LocalNameSelector(localName: ":has(> :scope)")
    #expect(tree.closest(paragraph, matching: parentOfScope) == section)
  }

  // Element-matches.js: the element is its own scoping root.
  @Test func matches() {
    #expect(tree.matches(paragraph, selector: LocalNameSelector(localName: "p")))
    #expect(!tree.matches(paragraph, selector: LocalNameSelector(localName: "section")))
    #expect(tree.matches(paragraph, selector: LocalNameSelector(localName: ":scope")))
  }

  // Only elements match, and only elements are tried.
  @Test func nodesThatAreNotElements() {
    #expect(!tree.matches(text, selector: LocalNameSelector(localName: "p")))
    #expect(tree.closest(text, matching: LocalNameSelector(localName: "p")) == nil)
  }
}
