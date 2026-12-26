import DOM

/// `<p>one<em>two</em>three</p><p>four</p>` in the body of an
/// ``HTMLDocumentFixture``, for the range tests.
///
/// It holds only the names of the nodes; the tree stays with the test.
struct ParagraphsFixture {
  let document: HTMLDocumentFixture
  let first: NodeID
  let one: NodeID
  let emphasis: NodeID
  let two: NodeID
  let three: NodeID
  let second: NodeID
  let four: NodeID

  var body: NodeID { document.body }

  init(in tree: inout DOMTree) throws {
    document = try HTMLDocumentFixture(in: &tree)
    let owner = document.document
    first = try tree.append(tree.createElement("p", in: owner), to: document.body)
    one = try tree.append(tree.createTextNode("one", in: owner), to: first)
    emphasis = try tree.append(tree.createElement("em", in: owner), to: first)
    two = try tree.append(tree.createTextNode("two", in: owner), to: emphasis)
    three = try tree.append(tree.createTextNode("three", in: owner), to: first)
    second = try tree.append(tree.createElement("p", in: owner), to: document.body)
    four = try tree.append(tree.createTextNode("four", in: owner), to: second)
  }
}

/// A range from (`startNode`, `startOffset`) to (`endNode`, `endOffset`).
func range(
  _ startNode: NodeID, _ startOffset: Int, _ endNode: NodeID, _ endOffset: Int
) -> StaticRange {
  StaticRange(
    start: BoundaryPoint(node: startNode, offset: startOffset),
    end: BoundaryPoint(node: endNode, offset: endOffset))
}
