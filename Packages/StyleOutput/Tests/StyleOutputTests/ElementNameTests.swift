import Foundation
import StyleOutput
import Testing

@Suite struct ElementNameTests {
  @Test func anElementHasNoNameUntilGivenOne() {
    var tree = StyledTree()
    let root = tree.setRoot(style: ComputedStyle(), origin: .init(node: 1))
    let child = tree.appendElement(style: ComputedStyle(), origin: .init(node: 2), to: root)

    #expect(tree.elementName(of: root) == nil)
    #expect(tree.elementName(of: child) == nil)
  }

  @Test func keepsTheNameAnElementIsAddedWith() {
    var tree = StyledTree()
    let root = tree.setRoot(
      style: ComputedStyle(), origin: .init(node: 1), elementName: "html")
    let fieldset = tree.appendElement(
      style: ComputedStyle(), origin: .init(node: 2), elementName: "fieldset", to: root)
    let text = tree.appendText("text", origin: .init(node: 3), to: fieldset)

    #expect(tree.elementName(of: root) == "html")
    #expect(tree.elementName(of: fieldset) == "fieldset")
    #expect(tree.elementName(of: text) == nil)
  }

  @Test func readsTheFieldsetFixture() throws {
    let tree = try Fixture.fieldset.styledTree()
    let names = (0..<tree.count).map(StyledNodeID.init(index:)).map { tree.elementName(of: $0) }

    #expect(names == ["html", "body", "fieldset", "legend", nil, "div", nil])
  }

  @Test func writesTheNameInItsElement() throws {
    var tree = StyledTree()
    tree.setRoot(style: ComputedStyle(), origin: .init(node: 1), elementName: "fieldset")

    let json = String(decoding: try JSONEncoder().encode(tree), as: UTF8.self)

    #expect(json.contains(#""element":"fieldset""#))
    #expect(try JSONDecoder().decode(StyledTree.self, from: Data(json.utf8)) == tree)
  }
}
