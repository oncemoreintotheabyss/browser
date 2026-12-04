import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/Text-splitText.html and dom/nodes/Text-wholeText.html. Each test
// carries the upstream test's name.
@Suite struct TextSplittingTests {
  var tree = DOMTree()
  let document: NodeID

  init() {
    document = tree.createDocument(language: .html)
  }

  // "Split text after end of data"
  @Test mutating func splitTextAfterTheEnd() {
    let text = tree.createTextNode("camembert", in: document)
    var copy = tree
    #expect(throws: DOMError.indexSize) { try copy.splitText(text, at: 10) }
  }

  // "Split empty text", "Split text at beginning", "Split text at end",
  // "Split root"
  @Test(arguments: [
    ("", 0, "", ""),
    ("comté", 0, "", "comté"),
    ("comté", 5, "comté", ""),
    ("comté", 3, "com", "té"),
  ])
  mutating func splitTextWithoutAParent(
    data: String,
    offset: Int,
    kept: String,
    split: String
  ) throws {
    let text = tree.createTextNode(data, in: document)
    let created = try tree.splitText(text, at: offset)
    let newText = try #require(created)
    #expect(tree.data(of: text) == kept)
    #expect(tree.data(of: newText) == split)
    #expect(tree.parent(of: newText) == nil)
    #expect(tree.kind(of: newText) == .text)
  }

  // "Split child"
  @Test mutating func splitTextWithAParent() throws {
    let parent = try tree.createElement("div", in: document)
    let text = tree.createTextNode("bleu", in: document)
    try tree.append(text, to: parent)
    tree.startRecordingChanges()
    let split = try tree.splitText(text, at: 2)
    let newText = try #require(split)
    #expect(tree.data(of: text) == "bl")
    #expect(tree.data(of: newText) == "eu")
    #expect(tree.nextSibling(of: text) == newText)
    #expect(tree.parent(of: newText) == parent)
    let changes = tree.takeChanges()
    #expect(
      changes == [
        .inserted(newText, parent: parent, previousSibling: text, nextSibling: nil),
        .characterDataChanged(text, oldValue: "bleu"),
      ])
  }

  // Only text nodes and CDATA sections split.
  @Test mutating func onlyTextSplits() throws {
    let comment = tree.createComment("comment", in: document)
    let split = try tree.splitText(comment, at: 2)
    #expect(split == nil)
    #expect(tree.data(of: comment) == "comment")
  }

  // "wholeText returns text of all Text nodes logically adjacent to the node,
  // in document order."
  @Test mutating func wholeText() throws {
    let parent = try tree.createElement("div", in: document)
    let first = tree.createTextNode("a", in: document)
    let second = tree.createTextNode("b", in: document)
    let third = tree.createTextNode("c", in: document)
    #expect(tree.wholeText(of: first) == "a")
    try tree.append(first, to: parent)
    #expect(tree.wholeText(of: first) == "a")
    try tree.append(second, to: parent)
    #expect(tree.wholeText(of: first) == "ab")
    #expect(tree.wholeText(of: second) == "ab")
    try tree.append(third, to: parent)
    for text in [first, second, third] {
      #expect(tree.wholeText(of: text) == "abc")
    }
    let anchor = try tree.createElement("a", in: document)
    try tree.append(tree.createTextNode("I'm an Anchor", in: document), to: anchor)
    try tree.insert(anchor, into: parent, before: third)
    try tree.append(try tree.createElement("span", in: document), to: parent)
    #expect(tree.wholeText(of: first) == "ab")
    #expect(tree.wholeText(of: second) == "ab")
    #expect(tree.wholeText(of: third) == "c")
    #expect(tree.wholeText(of: anchor) == nil)
  }
}
