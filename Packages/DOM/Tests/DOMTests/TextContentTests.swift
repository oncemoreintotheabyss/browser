import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/Node-textContent.html. Each test carries the upstream test's name.
@Suite struct TextContentTests {
  var tree = DOMTree()
  let fixture: HTMLDocumentFixture
  var document: NodeID { fixture.document }

  init() throws {
    fixture = try HTMLDocumentFixture(in: &tree)
  }

  /// Appends a comment, a text node, and a processing instruction to `parent`.
  mutating func appendMixedChildren(to parent: NodeID) throws {
    try tree.append(tree.createComment(" abc ", in: document), to: parent)
    try tree.append(tree.createTextNode("\tDEF\t", in: document), to: parent)
    let instruction = try tree.createProcessingInstruction(target: "x", data: " ghi ", in: document)
    try tree.append(instruction, to: parent)
  }

  mutating func makeParents() throws -> [NodeID] {
    [try tree.createElement("div", in: document), tree.createDocumentFragment(in: document)]
  }

  // "For an empty Element, textContent should be the empty string" and "For an
  // empty DocumentFragment, textContent should be the empty string"
  @Test mutating func emptyParents() throws {
    for parent in try makeParents() {
      #expect(tree.textContent(of: parent)?.isEmpty == true)
    }
  }

  // "Element with children", "Element with descendants", "DocumentFragment
  // with children", and "DocumentFragment with descendants"
  @Test mutating func parentsWithChildrenAndDescendants() throws {
    for parent in try makeParents() {
      try appendMixedChildren(to: parent)
      #expect(tree.textContent(of: parent) == "\tDEF\t")
    }
    for parent in try makeParents() {
      let child = try tree.append(tree.createElement("div", in: document), to: parent)
      try appendMixedChildren(to: child)
      try tree.append(tree.createTextNode("after", in: document), to: parent)
      #expect(tree.textContent(of: parent) == "\tDEF\tafter")
    }
  }

  // "For an empty Text, textContent should be the empty string" through "For a
  // Comment with data, textContent should be that data"
  @Test mutating func characterData() throws {
    for data in ["", "abc"] {
      let text = tree.createTextNode(data, in: document)
      #expect(tree.textContent(of: text) == data)
      let comment = tree.createComment(data, in: document)
      #expect(tree.textContent(of: comment) == data)
      let instruction = try tree.createProcessingInstruction(target: "x", data: data, in: document)
      #expect(tree.textContent(of: instruction) == data)
    }
  }

  // "For Documents created by ..., textContent should be null" and "For
  // DocumentType created by ..., textContent should be null"
  @Test func documentsAndDoctypesHaveNone() {
    #expect(tree.textContent(of: document) == nil)
    #expect(tree.textContent(of: fixture.doctype) == nil)
  }

  // "Element without children set to ...", "Element with empty text node as
  // child set to ...", "Element with children set to ...", "Element with
  // descendants set to ...", and the same four for DocumentFragment.
  @Test(arguments: ["", "42", "abc", "<b>xyz</b>", "d\0e"])
  mutating func settingOnParents(value: String) throws {
    func check(_ parent: NodeID) {
      if value.isEmpty {
        #expect(tree.textContent(of: parent)?.isEmpty == true)
        #expect(tree.firstChild(of: parent) == nil)
        return
      }
      #expect(tree.textContent(of: parent) == value)
      let children = tree.children(of: parent)
      #expect(children.count == 1)
      #expect(children.first.map { tree.kind(of: $0) } == .text)
      #expect(children.first.flatMap { tree.data(of: $0) } == value)
    }
    for parent in try makeParents() {
      tree.setTextContent(value, of: parent)
      check(parent)
    }
    for parent in try makeParents() {
      let text = try tree.append(tree.createTextNode("", in: document), to: parent)
      tree.setTextContent(value, of: parent)
      check(parent)
      #expect(tree.parent(of: text) == nil)
    }
    for parent in try makeParents() {
      try appendMixedChildren(to: parent)
      tree.setTextContent(value, of: parent)
      check(parent)
    }
    for parent in try makeParents() {
      let child = try tree.append(tree.createElement("div", in: document), to: parent)
      try appendMixedChildren(to: child)
      tree.setTextContent(value, of: parent)
      check(parent)
      #expect(tree.children(of: child).count == 3)
    }
  }

  // "For a Text, textContent should set the data", "For a
  // ProcessingInstruction, textContent should set the data", and "For a
  // Comment, textContent should set the data"
  @Test mutating func settingOnCharacterData() throws {
    let nodes = [
      tree.createTextNode("abc", in: document),
      try tree.createProcessingInstruction(target: "x", data: "abc", in: document),
      tree.createComment("abc", in: document),
    ]
    for node in nodes {
      tree.setTextContent("def", of: node)
      #expect(tree.textContent(of: node) == "def")
      #expect(tree.data(of: node) == "def")
    }
    #expect(tree.target(of: nodes[1]) == "x")
  }

  // "For Documents created by ..., setting textContent should do nothing" and
  // "For DocumentType created by ..., setting textContent should do nothing"
  @Test mutating func settingOnDocumentsAndDoctypesDoesNothing() {
    tree.setTextContent("a", of: document)
    #expect(tree.textContent(of: document) == nil)
    #expect(tree.children(of: document) == [fixture.doctype, fixture.documentElement])
    tree.setTextContent("b", of: fixture.doctype)
    #expect(tree.textContent(of: fixture.doctype) == nil)
    #expect(tree.name(of: fixture.doctype) == "html")
  }

  // Not from web-platform-tests: CDATA sections are Text nodes, so their data
  // is part of the descendant text content.
  // https://dom.spec.whatwg.org/#concept-descendant-text-content
  @Test mutating func cdataSectionsCount() throws {
    let xml = tree.createDocument(language: .xml)
    let element = try tree.createElement("a", in: xml)
    try tree.append(tree.createTextNode("one", in: xml), to: element)
    try tree.append(tree.createCDATASection("two", in: xml), to: element)
    #expect(tree.textContent(of: element) == "onetwo")
  }
}
