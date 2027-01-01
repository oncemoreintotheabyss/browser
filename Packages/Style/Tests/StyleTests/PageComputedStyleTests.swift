import DOM
import DocumentParser
import PageStyle
import Style
import Synchronization
import Testing

/// Counts how often the page's `style` element is read, which is once each time it is styled
/// (`authorStylesheets`), and allows everything or nothing.
private final class CountingPolicy: InlineStylePolicy {
  private let count = Mutex(0)
  private let allows: Bool

  init(allows: Bool = true) { self.allows = allows }

  var stylings: Int { count.withLock { $0 } }

  func allowsStyleElement(_ element: NodeID, text: String, in tree: DOMTree) -> Bool {
    count.withLock { $0 += 1 }
    return allows
  }

  func allowsStyleAttribute(_ element: NodeID, value: String, in tree: DOMTree) -> Bool {
    allows
  }
}

/// `getComputedStyle()` as a page's scripts see it, over `Tests/Fixtures/ComputedStyle/page.html`:
/// what it reads, and that it styles the page again only once something changed.
struct PageComputedStyleTests {
  private let policy = CountingPolicy()
  private let computedStyle: PageComputedStyle
  private var tree = DocumentTree()
  private let document: NodeID
  private let paragraph: NodeID

  init() throws {
    computedStyle = PageComputedStyle(
      environment: MediaEnvironment(width: 800, height: 600), policy: policy)
    document = tree.parseDocument(try Fixtures.text("ComputedStyle/page.html"))
    paragraph = try #require(tree.dom.elements(withTagName: "p", in: document).first)
  }

  private func value(_ property: String, pseudoElement: String? = nil) -> String {
    computedStyle.propertyValue(property, of: paragraph, pseudoElement: pseudoElement, in: tree)
  }

  @Test func readsLonghandsShorthandsAndCustomProperties() {
    #expect(value("margin-top") == "1px")
    #expect(value("margin") == "1px 2px")
    #expect(value("margin-inline") == "2px")
    #expect(value("--note") == "kept")
    #expect(value("nonsense").isEmpty)
  }

  @Test func readsAPseudoElementsStyle() {
    #expect(value("color", pseudoElement: "::before") == "rgb(1, 2, 3)")
    #expect(value("color", pseudoElement: "::after").isEmpty)
  }

  @Test func readsWithoutAChangeStyleThePageOnce() {
    _ = value("margin-top")
    _ = value("margin-left")
    _ = value("--note")
    #expect(policy.stylings == 1)
  }

  @Test mutating func aWrittenStyleAttributeIsRead() throws {
    _ = value("margin-top")
    try tree.dom.setAttribute("style", "margin-top: 7px", on: paragraph)
    #expect(value("margin-top") == "7px")
  }

  @Test mutating func aStyleElementWhoseTextChangedIsRead() throws {
    _ = value("margin-top")
    let sheet = try #require(tree.dom.elements(withTagName: "style", in: document).first)
    let text = try #require(tree.dom.firstChild(of: sheet))
    tree.dom.setData("p { margin-top: 8px }", of: text)
    #expect(value("margin-top") == "8px")
  }

  @Test mutating func anAddedStyleElementIsRead() throws {
    _ = value("margin-top")
    let body = try #require(tree.dom.parent(of: paragraph))
    let sheet = try tree.dom.append(
      tree.dom.createElement("style", in: document), to: body)
    try tree.dom.append(tree.dom.createTextNode("p { margin-top: 9px }", in: document), to: sheet)
    #expect(value("margin-top") == "9px")
  }

  @Test func aResizedViewportIsRead() {
    #expect(value("margin-top") == "1px")
    #expect(value("width") == "400px")
    computedStyle.environment.width = 1000
    #expect(value("margin-top") == "5px")
    #expect(value("width") == "500px")
  }

  @Test func aNewPolicyIsAsked() {
    #expect(value("margin-top") == "1px")
    computedStyle.policy = CountingPolicy(allows: false)
    #expect(value("margin-top") == "16px")
  }

  @Test func anotherTreeWithTheSameCountAndNodeIDsIsStyledItself() throws {
    var other = DocumentTree()
    let html = try Fixtures.text("ComputedStyle/page.html")
    other.parseDocument(html.replacing("margin: 1px 2px", with: "margin: 3px 4px"))
    try #require(other.dom.mutationCount == tree.dom.mutationCount)

    #expect(value("margin-top") == "1px")
    #expect(
      computedStyle.propertyValue(
        "margin-top", of: paragraph, pseudoElement: nil, in: other) == "3px")
  }
}
