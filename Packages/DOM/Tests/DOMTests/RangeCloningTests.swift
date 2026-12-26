import Testing

@testable import DOM

/// Cloning a range's contents on `<p>one<em>two</em>three</p><p>four</p>`.
/// Written from the standard's algorithm.
///
/// https://dom.spec.whatwg.org/#concept-range-clone
@Suite struct RangeCloningTests {
  var tree = DOMTree()
  let nodes: ParagraphsFixture

  init() throws {
    nodes = try ParagraphsFixture(in: &tree)
  }

  @Test mutating func aCollapsedRangeClonesNothing() throws {
    let fragment = try tree.cloneContents(of: range(nodes.one, 1, nodes.one, 1))

    #expect(tree.kind(of: fragment) == .documentFragment)
    #expect(!tree.hasChildren(fragment))
  }

  @Test mutating func clonesPartOfOneTextNode() throws {
    let fragment = try tree.cloneContents(of: range(nodes.three, 1, nodes.three, 4))

    #expect(tree.childrenMarkup(of: fragment) == "hre")
    #expect(tree.data(of: nodes.three) == "three")
  }

  @Test mutating func clonesPartialTextAtTheEndsAndWholeChildrenBetween() throws {
    let fragment = try tree.cloneContents(of: range(nodes.one, 1, nodes.three, 2))

    #expect(tree.childrenMarkup(of: fragment) == "ne<em>two</em>th")
    #expect(tree.childrenMarkup(of: nodes.first) == "one<em>two</em>three")
  }

  @Test mutating func clonesPartiallyContainedElementsWithTheirPartOfTheRange() throws {
    let fragment = try tree.cloneContents(of: range(nodes.two, 1, nodes.four, 2))

    #expect(tree.childrenMarkup(of: fragment) == "<p><em>wo</em>three</p><p>fo</p>")
    #expect(tree.childrenMarkup(of: nodes.body) == "<p>one<em>two</em>three</p><p>four</p>")
  }

  @Test mutating func aContainedDoctypeCannotBeCloned() {
    let document = nodes.document.document

    #expect(throws: DOMError.hierarchyRequest) {
      try tree.cloneContents(of: range(document, 0, document, 1))
    }
  }
}
