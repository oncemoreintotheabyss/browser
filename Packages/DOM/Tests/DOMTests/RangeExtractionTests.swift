import Testing

@testable import DOM

/// Extracting and deleting a range's contents on
/// `<p>one<em>two</em>three</p><p>four</p>`. Written from the standard's
/// algorithms.
///
/// https://dom.spec.whatwg.org/#concept-range-extract
/// https://dom.spec.whatwg.org/#dom-range-deletecontents
@Suite struct RangeExtractionTests {
  var tree = DOMTree()
  let nodes: ParagraphsFixture

  init() throws {
    nodes = try ParagraphsFixture(in: &tree)
  }

  @Test mutating func extractsPartOfOneTextNode() throws {
    var extracted = range(nodes.three, 1, nodes.three, 4)

    let fragment = try tree.extractContents(of: &extracted)

    #expect(tree.childrenMarkup(of: fragment) == "hre")
    #expect(tree.data(of: nodes.three) == "te")
    #expect(extracted == range(nodes.three, 1, nodes.three, 1))
  }

  @Test mutating func extractsPartialTextAtTheEndsAndMovesWholeChildren() throws {
    var extracted = range(nodes.one, 1, nodes.three, 2)

    let fragment = try tree.extractContents(of: &extracted)

    #expect(tree.childrenMarkup(of: fragment) == "ne<em>two</em>th")
    #expect(tree.parent(of: nodes.emphasis) == fragment)
    #expect(tree.childrenMarkup(of: nodes.first) == "oree")
    #expect(extracted == range(nodes.first, 1, nodes.first, 1))
  }

  @Test mutating func leavesPartiallyContainedElementsWithWhatIsOutsideTheRange() throws {
    var extracted = range(nodes.two, 1, nodes.four, 2)

    let fragment = try tree.extractContents(of: &extracted)

    #expect(tree.childrenMarkup(of: fragment) == "<p><em>wo</em>three</p><p>fo</p>")
    #expect(tree.childrenMarkup(of: nodes.body) == "<p>one<em>t</em></p><p>ur</p>")
    #expect(extracted == range(nodes.body, 1, nodes.body, 1))
  }

  @Test mutating func aContainedDoctypeCannotBeExtracted() {
    let document = nodes.document.document
    var extracted = range(document, 0, document, 1)

    #expect(throws: DOMError.hierarchyRequest) {
      try tree.extractContents(of: &extracted)
    }
    #expect(tree.firstChild(of: document) == nodes.document.doctype)
  }

  @Test mutating func deletesPartOfOneTextNode() throws {
    var deleted = range(nodes.three, 1, nodes.three, 4)

    try tree.deleteContents(of: &deleted)

    #expect(tree.data(of: nodes.three) == "te")
    #expect(deleted == range(nodes.three, 1, nodes.three, 1))
  }

  @Test mutating func deletesTheContainedNodesAndThePartsOfTheEnds() throws {
    var deleted = range(nodes.two, 1, nodes.four, 2)

    try tree.deleteContents(of: &deleted)

    #expect(tree.childrenMarkup(of: nodes.body) == "<p>one<em>t</em></p><p>ur</p>")
    #expect(deleted == range(nodes.body, 1, nodes.body, 1))
  }

  @Test mutating func deletesWholeChildrenBetweenTextEnds() throws {
    var deleted = range(nodes.one, 1, nodes.three, 2)

    try tree.deleteContents(of: &deleted)

    #expect(tree.childrenMarkup(of: nodes.first) == "oree")
    #expect(tree.parent(of: nodes.emphasis) == nil)
    #expect(deleted == range(nodes.first, 1, nodes.first, 1))
  }

  @Test mutating func deletesAContainedDoctype() throws {
    let document = nodes.document.document
    var deleted = range(document, 0, document, 1)

    try tree.deleteContents(of: &deleted)

    #expect(tree.firstChild(of: document) == nodes.document.documentElement)
    #expect(deleted == range(document, 0, document, 0))
  }
}
