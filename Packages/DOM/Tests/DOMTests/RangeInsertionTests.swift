import Testing

@testable import DOM

/// Inserting a node into a range, and surrounding a range's contents, on
/// `<p>one<em>two</em>three</p><p>four</p>`. Written from the standard's
/// algorithms.
///
/// https://dom.spec.whatwg.org/#concept-range-insert
/// https://dom.spec.whatwg.org/#dom-range-surroundcontents
@Suite struct RangeInsertionTests {
  var tree = DOMTree()
  let nodes: ParagraphsFixture

  init() throws {
    nodes = try ParagraphsFixture(in: &tree)
  }

  @Test mutating func insertingAtATextStartSplitsTheText() throws {
    let bold = try tree.createElement("b", in: nodes.document.document)
    var target = range(nodes.one, 1, nodes.one, 1)

    try tree.insert(bold, into: &target)

    #expect(tree.childrenMarkup(of: nodes.first) == "o<b></b>ne<em>two</em>three")
    #expect(target == range(nodes.one, 1, nodes.first, 2))
  }

  @Test mutating func insertsAFragmentsChildrenAtAnElementStart() throws {
    let document = nodes.document.document
    let fragment = tree.createDocumentFragment(in: document)
    try tree.append(tree.createTextNode("x", in: document), to: fragment)
    try tree.append(tree.createElement("i", in: document), to: fragment)
    var target = range(nodes.first, 1, nodes.first, 3)

    try tree.insert(fragment, into: &target)

    #expect(tree.childrenMarkup(of: nodes.first) == "onex<i></i><em>two</em>three")
    #expect(target == range(nodes.first, 1, nodes.first, 3))
  }

  @Test mutating func aCollapsedRangeEndsAfterTheInsertedFragment() throws {
    let document = nodes.document.document
    let fragment = tree.createDocumentFragment(in: document)
    try tree.append(tree.createTextNode("x", in: document), to: fragment)
    try tree.append(tree.createElement("i", in: document), to: fragment)
    var target = range(nodes.first, 1, nodes.first, 1)

    try tree.insert(fragment, into: &target)

    #expect(target == range(nodes.first, 1, nodes.first, 3))
  }

  @Test mutating func checksTheInsertionBeforeSplittingTheText() {
    let doctype = tree.createDocumentType(name: "html", in: nodes.document.document)
    var target = range(nodes.one, 1, nodes.one, 1)

    #expect(throws: DOMError.hierarchyRequest) {
      try tree.insert(doctype, into: &target)
    }
    #expect(tree.data(of: nodes.one) == "one")
  }

  @Test mutating func aCommentStartTakesNoInsertion() throws {
    let document = nodes.document.document
    let comment = try tree.append(tree.createComment("note", in: document), to: nodes.first)
    let bold = try tree.createElement("b", in: document)
    var target = range(comment, 0, comment, 0)

    #expect(throws: DOMError.hierarchyRequest) {
      try tree.insert(bold, into: &target)
    }
  }
}
