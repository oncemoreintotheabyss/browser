import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/Node-normalize.html. Each test carries the upstream test's name.
@Suite struct NormalizationTests {
  var tree = DOMTree()
  let document: NodeID

  init() {
    document = tree.createDocument(language: .html)
  }

  mutating func appendText(_ data: String, to parent: NodeID) throws -> NodeID {
    try tree.append(tree.createTextNode(data, in: document), to: parent)
  }

  // "Node.normalize()"
  @Test mutating func mergesAdjacentTextNodes() throws {
    let fragment = tree.createDocumentFragment(in: document)
    let first = try appendText("1", to: fragment)
    let second = try appendText("2", to: fragment)
    #expect(tree.children(of: fragment).count == 2)
    #expect(tree.textContent(of: fragment) == "12")
    let element = try tree.append(tree.createElement("x", in: document), to: fragment)
    let third = try appendText("3", to: element)
    let fourth = try appendText("4", to: element)
    tree.normalize(document)
    #expect(tree.children(of: element).count == 2)
    #expect(tree.textContent(of: element) == "34")
    #expect(tree.children(of: fragment).count == 3)
    #expect(tree.data(of: first) == "1")
    tree.normalize(fragment)
    #expect(tree.children(of: fragment) == [first, element])
    #expect(tree.data(of: first) == "12")
    #expect(tree.data(of: second) == "2")
    #expect(tree.children(of: element) == [third])
    #expect(tree.data(of: third) == "34")
    #expect(tree.data(of: fourth) == "4")
  }

  // "Empty text nodes separated by a non-empty text node"
  @Test mutating func removesEmptyTextNodesAroundText() throws {
    let div = try tree.createElement("div", in: document)
    let first = try appendText("", to: div)
    let second = try appendText("a", to: div)
    let third = try appendText("", to: div)
    #expect(tree.children(of: div) == [first, second, third])
    tree.normalize(div)
    #expect(tree.children(of: div) == [second])
  }

  // "Empty text nodes"
  @Test mutating func removesEmptyTextNodes() throws {
    let div = try tree.createElement("div", in: document)
    _ = try appendText("", to: div)
    _ = try appendText("", to: div)
    tree.normalize(div)
    #expect(tree.children(of: div).isEmpty)
  }

  // "Non-text nodes with empty textContent values."
  @Test mutating func leavesOtherNodesAlone() throws {
    let xml = tree.createDocument(language: .xml)
    let div = try tree.createElement("div", in: xml)
    let nodes = [
      tree.createTextNode("a", in: xml),
      try tree.createProcessingInstruction(target: "pi", data: "", in: xml),
      tree.createTextNode("b", in: xml),
      try tree.createCDATASection("", in: xml),
      tree.createTextNode("c", in: xml),
      tree.createComment("", in: xml),
      tree.createTextNode("d", in: xml),
      try tree.createElement("el", in: xml),
      tree.createTextNode("e", in: xml),
    ]
    for node in nodes {
      try tree.append(node, to: div)
    }
    tree.normalize(div)
    #expect(tree.children(of: div) == nodes)
  }

  // Not from web-platform-tests: runs at several depths, and a run that ends
  // the tree.
  @Test mutating func normalizesEveryDescendant() throws {
    let root = try tree.createElement("div", in: document)
    _ = try appendText("a", to: root)
    _ = try appendText("", to: root)
    _ = try appendText("b", to: root)
    let child = try tree.append(tree.createElement("p", in: document), to: root)
    _ = try appendText("", to: child)
    let grandchild = try tree.append(tree.createElement("b", in: document), to: child)
    _ = try appendText("c", to: grandchild)
    _ = try appendText("d", to: grandchild)
    _ = try appendText("e", to: child)
    _ = try appendText("f", to: child)
    _ = try appendText("", to: root)
    tree.normalize(root)
    #expect(tree.children(of: root).map { tree.nodeName(of: $0) } == ["#text", "P"])
    #expect(tree.children(of: child).map { tree.nodeName(of: $0) } == ["B", "#text"])
    #expect(tree.children(of: grandchild).compactMap { tree.data(of: $0) } == ["cd"])
    #expect(tree.textContent(of: root) == "abcdef")
    #expect(tree.lastChild(of: child).flatMap { tree.data(of: $0) } == "ef")
  }
}
