import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78.
// Each test names the file under dom/nodes/ it came from.
@Suite struct TreeOrderTests {
  var tree = DOMTree()
  let fixture: HTMLDocumentFixture
  var document: NodeID { fixture.document }

  /// Every node of a varied forest: two documents with all kinds of node in
  /// them, and two subtrees that are in no document. This stands in for
  /// `testNodes` in upstream's `common.js`.
  var forest: [NodeID] = []

  init() throws {
    fixture = try HTMLDocumentFixture(in: &tree)
    let paragraph = try tree.append(tree.createElement("p", in: document), to: fixture.body)
    try tree.append(tree.createTextNode("one", in: document), to: paragraph)
    let emphasis = try tree.append(tree.createElement("em", in: document), to: paragraph)
    try tree.append(tree.createTextNode("two", in: document), to: emphasis)
    try tree.append(tree.createComment("three", in: document), to: paragraph)
    try tree.append(tree.createElement("hr", in: document), to: fixture.body)
    try tree.append(tree.createComment("end", in: document), to: document)

    let xml = tree.createDocument(language: .xml)
    let xmlRoot = try tree.append(tree.createElement("root", in: xml), to: xml)
    let instruction = try tree.createProcessingInstruction(target: "pi", data: "data", in: xml)
    try tree.append(instruction, to: xmlRoot)
    try tree.append(tree.createCDATASection("cdata", in: xml), to: xmlRoot)

    let detached = try tree.createElement("div", in: document)
    let detachedChild = try tree.append(tree.createElement("span", in: document), to: detached)
    try tree.append(tree.createTextNode("detached", in: document), to: detachedChild)
    try tree.append(tree.createTextNode("tail", in: document), to: detached)

    let fragment = tree.createDocumentFragment(in: document)
    try tree.append(tree.createElement("li", in: document), to: fragment)
    try tree.append(tree.createElement("li", in: document), to: fragment)

    for root in [document, xml, detached, fragment] {
      forest.append(root)
      forest.append(contentsOf: tree.descendants(of: root))
    }
  }

  /// The node before `node` in tree order, worked out the long way.
  func previous(_ node: NodeID) -> NodeID? {
    guard var current = tree.previousSibling(of: node) else { return tree.parent(of: node) }
    while let last = tree.lastChild(of: current) {
      current = last
    }
    return current
  }

  @Test func descendantsAreInTreeOrder() {
    #expect(
      tree.descendants(of: document).map { tree.nodeName(of: $0) } == [
        "html", "HTML", "HEAD", "TITLE", "#text", "BODY", "P", "#text", "EM", "#text", "#comment",
        "HR", "#comment",
      ]
    )
    #expect(
      tree.descendants(of: fixture.body).map { tree.nodeName(of: $0) } == [
        "P", "#text", "EM", "#text", "#comment", "HR",
      ]
    )
    #expect(tree.descendants(of: fixture.doctype).isEmpty)
  }

  @Test func followingWalksEveryNodeOnce() {
    var visited: [NodeID] = []
    var next = tree.following(document)
    while let node = next {
      visited.append(node)
      next = tree.following(node)
    }
    #expect(visited == tree.descendants(of: document))
  }

  @Test func followingStaysWithinItsRoot() throws {
    let paragraph = try #require(tree.firstChild(of: fixture.body))
    var visited: [NodeID] = []
    var next = tree.following(paragraph, within: paragraph)
    while let node = next {
      visited.append(node)
      next = tree.following(node, within: paragraph)
    }
    #expect(visited == tree.descendants(of: paragraph))
    #expect(tree.following(fixture.doctype, within: fixture.doctype) == nil)
    let rule = try #require(tree.lastChild(of: fixture.body))
    #expect(tree.following(rule, within: fixture.body) == nil)
    #expect(tree.following(rule).map { tree.nodeName(of: $0) } == "#comment")
  }

  @Test func followingSkippingDescendantsLeavesASubtree() throws {
    let paragraph = try #require(tree.firstChild(of: fixture.body))
    let rule = try #require(tree.lastChild(of: fixture.body))
    #expect(tree.followingSkippingDescendants(paragraph) == rule)
    #expect(tree.followingSkippingDescendants(paragraph, within: fixture.body) == rule)
    #expect(tree.followingSkippingDescendants(paragraph, within: paragraph) == nil)
    #expect(tree.followingSkippingDescendants(rule, within: fixture.body) == nil)
    #expect(tree.followingSkippingDescendants(fixture.head) == fixture.body)
    #expect(tree.followingSkippingDescendants(document) == nil)
  }

  @Test func ancestorsAreNearestFirst() throws {
    let paragraph = try #require(tree.firstChild(of: fixture.body))
    #expect(tree.ancestors(of: paragraph) == [fixture.body, fixture.documentElement, document])
    #expect(tree.ancestors(of: document).isEmpty)
  }

  // rootNode.html, "getRootNode() must return the context object when it does
  // not have any parent", "... the parent node of the context object when the
  // context object has a single ancestor not in a document", and "... the
  // document when a node is in document"
  @Test mutating func root() throws {
    let parent = try tree.createElement("div", in: document)
    let nodes = [
      try tree.createElement("div", in: document),
      tree.createTextNode("", in: document),
      try tree.createProcessingInstruction(target: "target", data: "data", in: document),
    ]
    for node in nodes {
      #expect(tree.root(of: node) == node)
      try tree.append(node, to: parent)
      #expect(tree.root(of: node) == parent)
    }
    #expect(tree.root(of: document) == document)
    try tree.append(parent, to: fixture.body)
    for node in nodes {
      #expect(tree.root(of: node) == document)
    }
  }

  // Node-isConnected.html, "Test with ordinary child nodes"
  @Test mutating func isConnected() throws {
    let nodes = [
      try tree.createElement("div", in: document),
      try tree.createElement("div", in: document),
      try tree.createElement("div", in: document),
    ]
    #expect(nodes.map { tree.isConnected($0) } == [false, false, false])
    try tree.append(nodes[0], to: fixture.body)
    #expect(nodes.map { tree.isConnected($0) } == [true, false, false])
    try tree.append(nodes[2], to: nodes[1])
    #expect(nodes.map { tree.isConnected($0) } == [true, false, false])
    try tree.append(nodes[1], to: nodes[0])
    #expect(nodes.map { tree.isConnected($0) } == [true, true, true])
    tree.remove(nodes[2])
    #expect(nodes.map { tree.isConnected($0) } == [true, true, false])
    tree.remove(nodes[0])
    #expect(nodes.map { tree.isConnected($0) } == [false, false, false])
    #expect(tree.isConnected(document))
  }

  // Node-contains.html, "... .contains(...)" for every pair of test nodes.
  @Test func contains() {
    for reference in forest {
      for other in forest {
        var ancestor: NodeID? = other
        while let current = ancestor, current != reference {
          ancestor = tree.parent(of: current)
        }
        #expect(tree.contains(other, within: reference) == (ancestor == reference))
      }
    }
  }

  // Node-compareDocumentPosition.html, "... .compareDocumentPosition(...)" for
  // every pair of test nodes.
  @Test func compareDocumentPosition() {
    for reference in forest {
      for other in forest {
        let result = tree.compareDocumentPosition(of: reference, with: other)
        if other == reference {
          #expect(result == [])
          continue
        }
        if tree.root(of: reference) != tree.root(of: other) {
          let preceding: DocumentPosition = [.disconnected, .implementationSpecific, .preceding]
          let following: DocumentPosition = [.disconnected, .implementationSpecific, .following]
          #expect(result == preceding || result == following)
          let opposite = tree.compareDocumentPosition(of: other, with: reference)
          #expect(opposite == (result == preceding ? following : preceding))
          continue
        }
        if tree.ancestors(of: reference).contains(other) {
          #expect(result == [.contains, .preceding])
          continue
        }
        if tree.ancestors(of: other).contains(reference) {
          #expect(result == [.containedBy, .following])
          continue
        }
        var earlier = previous(reference)
        while let current = earlier, current != other {
          earlier = previous(current)
        }
        #expect(result == (earlier == other ? .preceding : .following))
      }
    }
  }

  // https://dom.spec.whatwg.org/#dom-node-comparedocumentposition: the
  // constants' values. Not from web-platform-tests.
  @Test func documentPositionRawValues() {
    #expect(DocumentPosition.disconnected.rawValue == 1)
    #expect(DocumentPosition.preceding.rawValue == 2)
    #expect(DocumentPosition.following.rawValue == 4)
    #expect(DocumentPosition.contains.rawValue == 8)
    #expect(DocumentPosition.containedBy.rawValue == 16)
    #expect(DocumentPosition.implementationSpecific.rawValue == 32)
  }
}
