import DOM
import Testing

/// The count every mutation raises, recording on or off, which a reader that cached something
/// computed from the tree compares to know whether it is stale.
@Suite struct MutationCountTests {
  var tree = DOMTree()
  let document: NodeID
  let body: NodeID

  init() throws {
    document = tree.createDocument(language: .html)
    body = try tree.createElement("body", in: document)
    try tree.append(body, to: document)
  }

  @Test mutating func insertionsAndRemovalsRaiseTheCount() throws {
    let before = tree.mutationCount
    let div = try tree.append(tree.createElement("div", in: document), to: body)
    let afterInsertion = tree.mutationCount
    tree.remove(div)
    #expect(before < afterInsertion)
    #expect(afterInsertion < tree.mutationCount)
  }

  @Test mutating func attributeChangesRaiseTheCount() throws {
    let div = try tree.append(tree.createElement("div", in: document), to: body)
    let before = tree.mutationCount
    try tree.setAttribute("class", "a", on: div)
    let afterSetting = tree.mutationCount
    tree.removeAttribute("class", from: div)
    #expect(before < afterSetting)
    #expect(afterSetting < tree.mutationCount)
  }

  @Test mutating func characterDataChangesRaiseTheCount() throws {
    let text = try tree.append(tree.createTextNode("a", in: document), to: body)
    let before = tree.mutationCount
    tree.setData("b", of: text)
    #expect(before < tree.mutationCount)
  }

  @Test mutating func readsLeaveTheCountAlone() throws {
    let div = try tree.append(tree.createElement("div", in: document), to: body)
    let before = tree.mutationCount
    tree.removeAttribute("missing", from: div)
    _ = tree.children(of: body)
    #expect(tree.mutationCount == before)
  }
}
