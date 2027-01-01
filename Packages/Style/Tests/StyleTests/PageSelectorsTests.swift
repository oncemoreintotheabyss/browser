import DOM
import DocumentParser
import PageStyle
import ScriptEngineInterface
import Testing

/// `querySelector()` and its like as a page's scripts see them.
struct PageSelectorsTests {
  @Test func aSelectorMatchesElementsAndScopeIsTheElementAskedFrom() throws {
    var tree = DocumentTree()
    let document = tree.parseDocument(try Fixtures.text("ComputedStyle/page.html"))
    let division = try #require(tree.dom.elements(withTagName: "div", in: document).first)
    let paragraphs = tree.dom.elements(withTagName: "p", in: document)
    let selector = try PageSelectors().parseSelectorList(":scope > p")

    #expect(
      paragraphs.map { selector.matches($0, scopingRoot: division, in: tree.dom) }
        == [false, true])
  }

  @Test func textThatIsNotASelectorIsASyntaxError() {
    #expect(throws: DOMError.syntax) { try PageSelectors().parseSelectorList("p >") }
  }
}
