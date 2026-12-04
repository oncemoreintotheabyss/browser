import StyleOutput
import Testing

@Suite struct StyledTreeTests {
  private var block: ComputedStyle {
    var style = ComputedStyle()
    style.display = .block
    return style
  }

  @Test func startsEmpty() {
    let tree = StyledTree()

    #expect(tree.root == nil)
    #expect(tree.count == 0)
  }

  @Test func buildsInTheOrderNodesAreAppended() {
    var tree = StyledTree()
    let root = tree.setRoot(style: block, origin: .init(node: 1))
    let first = tree.appendElement(style: ComputedStyle(), origin: .init(node: 2), to: root)
    let text = tree.appendText("hello", origin: .init(node: 3), to: first)
    let second = tree.appendText("world", origin: .init(node: 4), to: root)

    #expect(tree.root == root)
    #expect(tree.count == 4)
    #expect(tree.children(of: root) == [first, second])
    #expect(tree.children(of: first) == [text])
    #expect(tree.firstChild(of: root) == first)
    #expect(tree.nextSibling(of: first) == second)
    #expect(tree.nextSibling(of: second) == nil)
    #expect(tree.parent(of: text) == first)
    #expect(tree.parent(of: root) == nil)
  }

  @Test func readsNodesByKind() {
    var tree = StyledTree()
    let root = tree.setRoot(style: block, origin: .init(node: 1))
    let text = tree.appendText("hello", origin: .init(node: 2), to: root)

    #expect(tree.kind(of: root) == .element)
    #expect(tree.kind(of: text) == .text)
    #expect(tree.text(of: root) == nil)
    #expect(tree.text(of: text) == "hello")
    #expect(tree.origin(of: text) == StyledNodeOrigin(node: 2))
  }

  @Test func textHasTheStyleOfItsParent() {
    var tree = StyledTree()
    let root = tree.setRoot(style: block, origin: .init(node: 1))
    let text = tree.appendText("hello", origin: .init(node: 2), to: root)

    #expect(tree.style(of: text) == block)
  }

  @Test func keepsPseudoElementsApartFromTheirElement() throws {
    let tree = try Fixture.generatedContent.styledTree()
    let list = tree.children(of: try #require(tree.root))[0]
    let item = tree.children(of: list)[0]
    let marker = tree.children(of: item)[0]
    let bullet = tree.children(of: marker)[0]

    #expect(tree.origin(of: item) == StyledNodeOrigin(node: 3))
    #expect(tree.origin(of: marker) == StyledNodeOrigin(node: 3, pseudoElement: .marker))
    #expect(tree.kind(of: marker) == .element)
    #expect(tree.text(of: bullet) == "\u{2022} ")
  }
}
