import Testing

@testable import DOM

/// Boundary points, static ranges, and the text in a range, on
/// `<p>one<em>two</em>three</p><p>four</p>` in a body. Written from the
/// standard's algorithms; web-platform-tests' range tests need a script
/// engine and are not ported yet.
@Suite struct RangeTests {
  var tree = DOMTree()
  let fixture: HTMLDocumentFixture
  let first: NodeID
  let one: NodeID
  let emphasis: NodeID
  let two: NodeID
  let three: NodeID
  let four: NodeID

  init() throws {
    fixture = try HTMLDocumentFixture(in: &tree)
    let document = fixture.document
    first = try tree.append(tree.createElement("p", in: document), to: fixture.body)
    one = try tree.append(tree.createTextNode("one", in: document), to: first)
    emphasis = try tree.append(tree.createElement("em", in: document), to: first)
    two = try tree.append(tree.createTextNode("two", in: document), to: emphasis)
    three = try tree.append(tree.createTextNode("three", in: document), to: first)
    let second = try tree.append(tree.createElement("p", in: document), to: fixture.body)
    four = try tree.append(tree.createTextNode("four", in: document), to: second)
  }

  private func point(_ node: NodeID, _ offset: Int) -> BoundaryPoint {
    BoundaryPoint(node: node, offset: offset)
  }

  @Test func indexCountsPrecedingSiblings() {
    #expect(tree.index(of: one) == 0)
    #expect(tree.index(of: three) == 2)
    #expect(tree.index(of: fixture.document) == 0)
  }

  @Test func lengthIsDataOrChildren() {
    #expect(tree.length(of: three) == 5)
    #expect(tree.length(of: first) == 3)
    #expect(tree.length(of: fixture.doctype) == 0)
  }

  @Test func ordersPointsInOneNodeByOffset() {
    #expect(tree.position(of: point(one, 1), relativeTo: point(one, 2)) == .before)
    #expect(tree.position(of: point(one, 2), relativeTo: point(one, 2)) == .equal)
    #expect(tree.position(of: point(one, 3), relativeTo: point(one, 2)) == .after)
  }

  @Test func ordersPointsInDifferentNodesByTreeOrder() {
    #expect(tree.position(of: point(one, 3), relativeTo: point(two, 0)) == .before)
    #expect(tree.position(of: point(four, 0), relativeTo: point(three, 5)) == .after)
  }

  @Test func ordersAPointInAnAncestorByChildIndex() {
    // (p, 1) is between "one" and the em.
    #expect(tree.position(of: point(first, 1), relativeTo: point(one, 3)) == .after)
    #expect(tree.position(of: point(first, 1), relativeTo: point(two, 0)) == .before)
    #expect(tree.position(of: point(two, 0), relativeTo: point(first, 1)) == .after)
    #expect(tree.position(of: point(one, 0), relativeTo: point(first, 1)) == .before)
  }

  @Test mutating func doesNotOrderPointsInDifferentTrees() {
    let other = tree.createDocument(language: .html)

    #expect(tree.position(of: point(one, 0), relativeTo: point(other, 0)) == nil)
  }

  @Test func validRangesFitTheirNodesAndDoNotRunBackwards() {
    #expect(tree.isValid(StaticRange(start: point(one, 1), end: point(four, 2))))
    #expect(!tree.isValid(StaticRange(start: point(four, 2), end: point(one, 1))))
    #expect(!tree.isValid(StaticRange(start: point(one, 4), end: point(four, 2))))
    #expect(StaticRange(collapsedAt: point(one, 1)).isCollapsed)
  }

  @Test func textInOneNode() {
    let range = StaticRange(start: point(three, 1), end: point(three, 4))

    #expect(tree.string(of: range) == "hre")
  }

  @Test func textAcrossNodes() {
    let range = StaticRange(start: point(one, 1), end: point(four, 2))

    #expect(tree.string(of: range) == "netwothreefo")
    #expect(
      tree.textParts(in: range) == [
        TextPart(node: one, range: 1..<3),
        TextPart(node: two, range: 0..<3),
        TextPart(node: three, range: 0..<5),
        TextPart(node: four, range: 0..<2),
      ])
  }

  @Test func textBetweenElementOffsets() {
    // From before the em to the end of the paragraph: "two" and "three".
    let range = StaticRange(start: point(first, 1), end: point(first, 3))

    #expect(tree.string(of: range) == "twothree")
  }

  @Test func textOfTheWholeBody() {
    let body = fixture.body
    let range = StaticRange(start: point(body, 0), end: point(body, tree.length(of: body)))

    #expect(tree.string(of: range) == "onetwothreefour")
  }

  @Test func containedNodes() {
    let range = StaticRange(start: point(one, 1), end: point(four, 2))

    #expect(tree.isContained(emphasis, in: range))
    #expect(tree.isContained(two, in: range))
    #expect(!tree.isContained(one, in: range))
    #expect(!tree.isContained(first, in: range))
  }
}
