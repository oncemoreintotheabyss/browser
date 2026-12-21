import Infra
import Testing

@testable import DOM

// Not from web-platform-tests: what this package promises about `DOMTree` as a
// Swift value, which the standard has nothing to say about.
@Suite struct DOMTreeValueTests {
  /// Compiles only when `Value` can cross threads.
  func requireSendable<Value: Sendable>(_: Value.Type) {}

  @Test func publicTypesAreSendable() {
    requireSendable(DOMTree.self)
    requireSendable(NodeID.self)
    requireSendable(NodeKind.self)
    requireSendable(Attribute.self)
    requireSendable(DOMError.self)
    requireSendable(DocumentLanguage.self)
    requireSendable(DocumentMode.self)
    requireSendable(DocumentPosition.self)
  }

  @Test func aCopyIsASnapshot() throws {
    var tree = DOMTree()
    let fixture = try HTMLDocumentFixture(in: &tree)
    let paragraph = try tree.append(tree.createElement("p", in: fixture.document), to: fixture.body)
    let snapshot = tree

    try tree.setAttribute("class", "changed", on: paragraph)
    let added = try tree.append(tree.createElement("hr", in: fixture.document), to: fixture.body)
    tree.remove(fixture.head)

    #expect(snapshot.children(of: fixture.body) == [paragraph])
    #expect(snapshot.attributes(of: paragraph).isEmpty)
    #expect(snapshot.parent(of: fixture.head) == fixture.documentElement)
    #expect(tree.children(of: fixture.body) == [paragraph, added])
    #expect(tree.attribute("class", of: paragraph) == "changed")
    #expect(tree.parent(of: fixture.head) == nil)
  }

  @Test func aSnapshotCanBeReadOnAnotherTaskWhileTheOriginalChanges() async throws {
    var tree = DOMTree()
    let fixture = try HTMLDocumentFixture(in: &tree)
    for _ in 0..<1_000 {
      try tree.append(tree.createElement("p", in: fixture.document), to: fixture.body)
    }
    let snapshot = tree
    let body = fixture.body
    let reader = Task.detached {
      snapshot.elements(withTagName: "p", in: body).count
    }
    for _ in 0..<1_000 {
      try tree.append(tree.createElement("p", in: fixture.document), to: fixture.body)
    }
    #expect(await reader.value == 1_000)
    #expect(tree.elements(withTagName: "p", in: fixture.body).count == 2_000)
  }

  @Test func nodeIDsSurviveMutation() throws {
    var tree = DOMTree()
    let fixture = try HTMLDocumentFixture(in: &tree)
    let paragraph = try tree.append(tree.createElement("p", in: fixture.document), to: fixture.body)
    let text = try tree.append(tree.createTextNode("kept", in: fixture.document), to: paragraph)
    for index in 0..<10_000 {
      let filler = try tree.createElement("div", in: fixture.document)
      try tree.insert(filler, into: fixture.body, before: index.isMultiple(of: 2) ? paragraph : nil)
    }
    tree.remove(paragraph)
    try tree.append(paragraph, to: fixture.head)
    #expect(tree.parent(of: text) == paragraph)
    #expect(tree.data(of: text) == "kept")
    #expect(tree.parent(of: paragraph) == fixture.head)
    #expect(tree.localName(of: paragraph) == "p")
  }

  @Test func nodesCanBeCreatedInTheDocumentOfAnyNode() throws {
    var tree = DOMTree()
    let fixture = try HTMLDocumentFixture(in: &tree)
    let element = try tree.createElement("DIV", in: fixture.body)
    #expect(tree.nodeDocument(of: element) == fixture.document)
    #expect(tree.localName(of: element) == "div")
    #expect(tree.namespaceURI(of: element) == String.htmlNamespace)
    let text = tree.createTextNode("text", in: element)
    #expect(tree.nodeDocument(of: text) == fixture.document)
    #expect(throws: DOMError.notSupported) {
      try tree.createCDATASection("data", in: fixture.body)
    }
    let fragment = tree.createDocumentFragment(in: text)
    #expect(tree.nodeDocument(of: fragment) == fixture.document)
  }
}
