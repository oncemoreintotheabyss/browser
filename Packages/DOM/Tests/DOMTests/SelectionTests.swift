import Testing

@testable import DOM

/// The Selection API's model: an anchor and a focus, and the range and
/// direction they make, on `<p>one</p><p>two</p>` in a body.
@Suite struct SelectionTests {
  var tree = DOMTree()
  let fixture: HTMLDocumentFixture
  let one: NodeID
  let two: NodeID

  init() throws {
    fixture = try HTMLDocumentFixture(in: &tree)
    let document = fixture.document
    let first = try tree.append(tree.createElement("p", in: document), to: fixture.body)
    one = try tree.append(tree.createTextNode("one", in: document), to: first)
    let second = try tree.append(tree.createElement("p", in: document), to: fixture.body)
    two = try tree.append(tree.createTextNode("two", in: document), to: second)
  }

  private func point(_ node: NodeID, _ offset: Int) -> BoundaryPoint {
    BoundaryPoint(node: node, offset: offset)
  }

  @Test func forwardsWhenTheFocusComesAfter() {
    let selection = Selection(anchor: point(one, 1), focus: point(two, 2))

    #expect(selection.direction(in: tree) == .forwards)
    #expect(selection.range(in: tree) == StaticRange(start: point(one, 1), end: point(two, 2)))
  }

  @Test func backwardsWhenTheFocusComesBefore() {
    let selection = Selection(anchor: point(two, 2), focus: point(one, 1))

    #expect(selection.direction(in: tree) == .backwards)
    #expect(selection.range(in: tree) == StaticRange(start: point(one, 1), end: point(two, 2)))
  }

  @Test func collapsedHasNoDirection() {
    let selection = Selection(collapsedAt: point(one, 2))

    #expect(selection.isCollapsed)
    #expect(selection.direction(in: tree) == .none)
    #expect(selection.range(in: tree)?.isCollapsed == true)
  }

  @Test func extendingMovesOnlyTheFocus() {
    var selection = Selection(collapsedAt: point(two, 1))

    selection.extend(to: point(one, 0))

    #expect(selection.anchor == point(two, 1))
    #expect(selection.focus == point(one, 0))
    #expect(selection.direction(in: tree) == .backwards)
  }

  @Test func selectsAllChildren() throws {
    let selection = Selection.allChildren(of: fixture.body, in: tree)
    let range = try #require(selection.range(in: tree))

    #expect(range == StaticRange(start: point(fixture.body, 0), end: point(fixture.body, 2)))
    #expect(tree.string(of: range) == "onetwo")
  }
}
