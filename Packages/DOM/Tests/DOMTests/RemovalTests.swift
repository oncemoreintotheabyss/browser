import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78.
// Each test names the file under dom/nodes/ it came from.
@Suite struct RemovalTests {
  var fixture: HTMLDocumentFixture
  var tree: DOMTree {
    get { fixture.tree }
    set { fixture.tree = newValue }
  }
  var document: NodeID { fixture.document }

  init() throws {
    fixture = try HTMLDocumentFixture()
  }

  mutating func makeNodes(in document: NodeID) throws -> [NodeID] {
    [
      try tree.createElement("a", in: document),
      tree.createTextNode("a", in: document),
      tree.createComment("a", in: document),
    ]
  }

  // Node-removeChild.html, "Passing a detached ... to removeChild should not
  // affect it." and "Passing a non-detached ... to removeChild should not
  // affect it."
  @Test mutating func removeChildRefusesNodesThatAreNotChildren() throws {
    let other = try HTMLDocumentFixture(tree: tree)
    tree = other.tree
    for owner in [fixture, other] {
      for node in try makeNodes(in: owner.document) {
        #expect(throws: DOMError.notFound) {
          try tree.removeChild(node, from: fixture.body)
        }
        #expect(tree.nodeDocument(of: node) == owner.document)
        try tree.append(node, to: owner.documentElement)
        #expect(throws: DOMError.notFound) {
          try tree.removeChild(node, from: fixture.body)
        }
        #expect(tree.nodeDocument(of: node) == owner.document)
        #expect(tree.parent(of: node) == owner.documentElement)
      }
    }
  }

  // Node-removeChild.html, "Calling removeChild on a ... with no children
  // should throw NOT_FOUND_ERR."
  @Test mutating func removeChildOnAChildlessNodeThrows() throws {
    for node in try makeNodes(in: document) {
      try tree.append(node, to: fixture.body)
      #expect(throws: DOMError.notFound) {
        try tree.removeChild(document, from: node)
      }
    }
  }

  // ChildNode-remove.js, "remove() should work if ... doesn't have a parent",
  // "... does have a parent", and "... does have a parent and siblings"
  @Test mutating func removeDetachesANode() throws {
    for node in try makeNodes(in: document) {
      let parent = try tree.createElement("div", in: document)
      #expect(tree.parent(of: node) == nil)
      tree.remove(node)
      #expect(tree.parent(of: node) == nil)

      try tree.append(node, to: parent)
      #expect(tree.parent(of: node) == parent)
      tree.remove(node)
      #expect(tree.parent(of: node) == nil)
      #expect(tree.children(of: parent).isEmpty)
      #expect(!tree.hasChildren(parent))

      let before = try tree.append(tree.createComment("before", in: document), to: parent)
      try tree.append(node, to: parent)
      let after = try tree.append(tree.createComment("after", in: document), to: parent)
      #expect(tree.parent(of: node) == parent)
      tree.remove(node)
      #expect(tree.parent(of: node) == nil)
      #expect(tree.previousSibling(of: node) == nil)
      #expect(tree.nextSibling(of: node) == nil)
      #expect(tree.children(of: parent) == [before, after])
      #expect(tree.nextSibling(of: before) == after)
      #expect(tree.previousSibling(of: after) == before)
    }
  }

  // Not from web-platform-tests: a removed subtree stays intact and can be
  // inserted again.
  @Test mutating func removedSubtreeKeepsItsChildren() throws {
    let child = try tree.append(tree.createTextNode("text", in: document), to: fixture.body)
    #expect(try tree.removeChild(fixture.body, from: fixture.documentElement) == fixture.body)
    #expect(tree.children(of: fixture.documentElement) == [fixture.head])
    #expect(tree.lastChild(of: fixture.documentElement) == fixture.head)
    #expect(tree.children(of: fixture.body) == [child])
    try tree.append(fixture.body, to: fixture.documentElement)
    #expect(tree.children(of: fixture.documentElement) == [fixture.head, fixture.body])
  }
}
