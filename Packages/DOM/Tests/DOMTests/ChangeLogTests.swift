import Infra
import Testing

@testable import DOM

@Suite struct ChangeLogTests {
  var tree = DOMTree()
  let document: NodeID
  let body: NodeID

  init() throws {
    document = tree.createDocument(language: .html)
    body = try tree.createElement("body", in: document)
    try tree.append(body, to: document)
  }

  @Test mutating func nothingIsRecordedUntilAsked() throws {
    let div = try tree.createElement("div", in: document)
    try tree.append(div, to: body)
    #expect(!tree.isRecordingChanges)
    #expect(tree.takeChanges().isEmpty)
  }

  @Test mutating func insertionsRecordTheParentAndSiblings() throws {
    let first = try tree.createElement("p", in: document)
    let second = try tree.createElement("p", in: document)
    let middle = tree.createTextNode("x", in: document)
    tree.startRecordingChanges()
    try tree.append(first, to: body)
    try tree.append(second, to: body)
    try tree.insert(middle, into: body, before: second)
    #expect(
      tree.takeChanges() == [
        .inserted(first, parent: body, previousSibling: nil, nextSibling: nil),
        .inserted(second, parent: body, previousSibling: first, nextSibling: nil),
        .inserted(middle, parent: body, previousSibling: first, nextSibling: second),
      ]
    )
    #expect(tree.takeChanges().isEmpty)
  }

  @Test mutating func removalsRecordTheOldParentAndSiblings() throws {
    let first = try tree.append(tree.createElement("p", in: document), to: body)
    let middle = try tree.append(tree.createElement("p", in: document), to: body)
    let last = try tree.append(tree.createElement("p", in: document), to: body)
    tree.startRecordingChanges()
    try tree.removeChild(middle, from: body)
    tree.remove(last)
    tree.remove(last)
    #expect(
      tree.takeChanges() == [
        .removed(middle, oldParent: body, oldPreviousSibling: first, oldNextSibling: last),
        .removed(last, oldParent: body, oldPreviousSibling: first, oldNextSibling: nil),
      ]
    )
  }

  @Test mutating func movingANodeIsARemovalThenAnInsertion() throws {
    let first = try tree.append(tree.createElement("p", in: document), to: body)
    let second = try tree.append(tree.createElement("p", in: document), to: body)
    tree.startRecordingChanges()
    try tree.append(first, to: body)
    #expect(
      tree.takeChanges() == [
        .removed(first, oldParent: body, oldPreviousSibling: nil, oldNextSibling: second),
        .inserted(first, parent: body, previousSibling: second, nextSibling: nil),
      ]
    )
  }

  @Test mutating func insertingAFragmentMovesEachChild() throws {
    let fragment = tree.createDocumentFragment(in: document)
    let first = try tree.append(tree.createTextNode("a", in: document), to: fragment)
    let second = try tree.append(tree.createTextNode("b", in: document), to: fragment)
    tree.startRecordingChanges()
    try tree.append(fragment, to: body)
    #expect(
      tree.takeChanges() == [
        .removed(first, oldParent: fragment, oldPreviousSibling: nil, oldNextSibling: second),
        .inserted(first, parent: body, previousSibling: nil, nextSibling: nil),
        .removed(second, oldParent: fragment, oldPreviousSibling: nil, oldNextSibling: nil),
        .inserted(second, parent: body, previousSibling: first, nextSibling: nil),
      ]
    )
  }

  @Test mutating func attributeChangesRecordTheOldValue() throws {
    let div = try tree.createElement("div", in: document)
    tree.startRecordingChanges()
    try tree.setAttribute("id", "a", on: div)
    try tree.setAttribute("id", "b", on: div)
    tree.setAttribute(
      Attribute(localName: "href", value: "x", namespace: String.xlinkNamespace), on: div)
    tree.removeAttribute("id", from: div)
    tree.removeAttribute("missing", from: div)
    tree.removeAttribute(localName: "href", namespace: String.xlinkNamespace, from: div)
    #expect(
      tree.takeChanges() == [
        .attributeSet(div, localName: "id", namespace: nil, oldValue: nil),
        .attributeSet(div, localName: "id", namespace: nil, oldValue: "a"),
        .attributeSet(div, localName: "href", namespace: String.xlinkNamespace, oldValue: nil),
        .attributeRemoved(div, localName: "id", namespace: nil, oldValue: "b"),
        .attributeRemoved(div, localName: "href", namespace: String.xlinkNamespace, oldValue: "x"),
      ]
    )
  }

  @Test mutating func characterDataChangesRecordTheOldValue() throws {
    let text = try tree.append(tree.createTextNode("a", in: document), to: body)
    let next = try tree.append(tree.createTextNode("b", in: document), to: body)
    tree.startRecordingChanges()
    tree.setData("c", of: text)
    tree.setTextContent("d", of: text)
    tree.normalize(body)
    #expect(
      tree.takeChanges() == [
        .characterDataChanged(text, oldValue: "a"),
        .characterDataChanged(text, oldValue: "c"),
        .characterDataChanged(text, oldValue: "d"),
        .removed(next, oldParent: body, oldPreviousSibling: text, oldNextSibling: nil),
      ]
    )
  }

  @Test mutating func stoppingKeepsWhatWasRecorded() throws {
    let div = try tree.createElement("div", in: document)
    tree.startRecordingChanges()
    try tree.append(div, to: body)
    tree.stopRecordingChanges()
    tree.remove(div)
    #expect(!tree.isRecordingChanges)
    #expect(
      tree.takeChanges() == [.inserted(div, parent: body, previousSibling: nil, nextSibling: nil)]
    )
  }

  @Test mutating func aCopyKeepsItsOwnLog() throws {
    let div = try tree.createElement("div", in: document)
    tree.startRecordingChanges()
    var copy = tree
    try copy.append(div, to: body)
    #expect(tree.takeChanges().isEmpty)
    #expect(copy.takeChanges().count == 1)
  }
}
