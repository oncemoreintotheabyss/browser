import Infra
import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78.
// Each test names the file under dom/nodes/ it came from and carries the
// upstream test's name.
@Suite struct CloningTests {
  var tree = DOMTree()
  let fixture: HTMLDocumentFixture
  var document: NodeID { fixture.document }

  init() throws {
    fixture = try HTMLDocumentFixture(in: &tree)
  }

  /// Node-cloneNode.html's `check_copy`.
  func expectCopy(_ copy: NodeID, of original: NodeID) {
    #expect(copy != original)
    #expect(tree.kind(of: copy) == tree.kind(of: original))
    #expect(tree.nodeName(of: copy) == tree.nodeName(of: original))
    #expect(tree.prefix(of: copy) == tree.prefix(of: original))
    #expect(tree.namespaceURI(of: copy) == tree.namespaceURI(of: original))
    #expect(tree.localName(of: copy) == tree.localName(of: original))
    #expect(tree.attributes(of: copy) == tree.attributes(of: original))
    #expect(tree.parent(of: copy) == nil)
  }

  // Node-cloneNode.html, "createTextNode", "createComment", and
  // "createProcessingInstruction"
  @Test mutating func characterData() throws {
    let nodes = [
      tree.createTextNode("hello world", in: document),
      tree.createComment("a comment", in: document),
      try tree.createProcessingInstruction(target: "target", data: "data", in: document),
    ]
    for node in nodes {
      let copy = tree.clone(node)
      expectCopy(copy, of: node)
      #expect(tree.data(of: copy) == tree.data(of: node))
      #expect(tree.target(of: copy) == tree.target(of: node))
      #expect(tree.nodeDocument(of: copy) == document)
    }
  }

  // Node-cloneNode.html, "createElement with attributes", "createElementNS
  // HTML", and "createElementNS non-HTML"
  @Test mutating func elements() throws {
    let element = try tree.createElement("foo", in: document)
    try tree.setAttribute("a", "b", on: element)
    try tree.setAttribute("c", "d", on: element)
    let copy = tree.clone(element)
    expectCopy(copy, of: element)
    #expect(tree.attributes(of: copy).count == 2)
    try tree.setAttribute("a", "changed", on: copy)
    #expect(tree.attribute("a", of: element) == "b")
    for namespace in [String.htmlNamespace, "http://www.example.com/"] {
      let namespaced = try tree.createElement(
        qualifiedName: "foo:div",
        namespace: namespace,
        in: document
      )
      let namespacedCopy = tree.clone(namespaced)
      expectCopy(namespacedCopy, of: namespaced)
    }
  }

  // Node-cloneNode.html, "implementation.createDocumentType"
  @Test mutating func doctype() {
    let doctype = tree.createDocumentType(
      name: "html",
      publicID: "public",
      systemID: "system",
      in: document
    )
    let copy = tree.clone(doctype)
    expectCopy(copy, of: doctype)
    #expect(tree.name(of: copy) == "html")
    #expect(tree.publicID(of: copy) == "public")
    #expect(tree.systemID(of: copy) == "system")
  }

  // Node-cloneNode.html, "implementation.createDocument" and
  // "implementation.createHTMLDocument"
  @Test mutating func documents() {
    let xml = tree.createDocument(language: .xml)
    let xmlCopy = tree.clone(xml)
    expectCopy(xmlCopy, of: xml)
    #expect(tree.contentType(of: xmlCopy) == "application/xml")
    #expect(!tree.isHTMLDocument(xmlCopy))
    #expect(tree.nodeDocument(of: xmlCopy) == xmlCopy)
    let htmlCopy = tree.clone(document)
    expectCopy(htmlCopy, of: document)
    #expect(tree.isHTMLDocument(htmlCopy))
    #expect(tree.children(of: htmlCopy).isEmpty)
  }

  // Node-cloneNode.html, "node with children"
  @Test mutating func nodeWithChildren() throws {
    let parent = try tree.createElement("div", in: document)
    let first = try tree.append(tree.createElement("div", in: document), to: parent)
    let second = try tree.append(tree.createElement("div", in: document), to: parent)
    let grandchild = try tree.append(tree.createElement("div", in: document), to: second)
    let deep = tree.clone(parent, subtree: true)
    expectCopy(deep, of: parent)
    let children = tree.children(of: deep)
    #expect(children.count == 2)
    #expect(!children.contains(first) && !children.contains(second))
    #expect(tree.children(of: children[0]).isEmpty)
    #expect(tree.children(of: children[1]).count == 1)
    #expect(tree.children(of: children[1]) != [grandchild])
    #expect(tree.children(of: parent) == [first, second])
    #expect(tree.children(of: second) == [grandchild])
    let shallow = tree.clone(parent, subtree: false)
    expectCopy(shallow, of: parent)
    #expect(tree.children(of: shallow).isEmpty)
  }

  // Not from web-platform-tests: a document cloned with its subtree becomes
  // the node document of the copies.
  // https://dom.spec.whatwg.org/#concept-node-clone
  @Test mutating func documentWithSubtree() throws {
    try tree.append(tree.createComment("end", in: document), to: document)
    let copy = tree.clone(document, subtree: true)
    #expect(
      tree.children(of: copy).map { tree.nodeName(of: $0) } == ["html", "HTML", "#comment"]
    )
    let html = try #require(tree.children(of: copy).dropFirst().first)
    #expect(tree.children(of: html).map { tree.nodeName(of: $0) } == ["HEAD", "BODY"])
    #expect(tree.textContent(of: html) == "title")
    #expect(tree.nodeDocument(of: html) == copy)
    let title = try #require(tree.firstChild(of: html).flatMap { tree.firstChild(of: $0) })
    #expect(tree.nodeDocument(of: title) == copy)
    #expect(tree.parent(of: html) == copy)
    #expect(tree.children(of: document).count == 3)
  }

  // Document-importNode.html, "No 'deep' argument.", "True 'deep' argument.",
  // and "False 'deep' argument."
  @Test mutating func importNode() throws {
    let other = try HTMLDocumentFixture(in: &tree)
    let div = try tree.append(tree.createElement("div", in: other.document), to: other.body)
    let span = try tree.append(tree.createElement("span", in: other.document), to: div)
    for subtree in [false, true] {
      let imported = try tree.importNode(div, into: document, subtree: subtree)
      #expect(tree.nodeDocument(of: div) == other.document)
      #expect(tree.nodeDocument(of: span) == other.document)
      #expect(tree.nodeDocument(of: imported) == document)
      #expect(tree.parent(of: imported) == nil)
      let child = tree.firstChild(of: imported)
      #expect((child != nil) == subtree)
      #expect(child.map { tree.nodeDocument(of: $0) } == (subtree ? document : nil))
    }
    #expect(try tree.importNode(div, into: document) != div)
  }

  // Document-importNode.html, "Import a DocumentType node." and "Import a
  // DocumentType node that has a parent."
  @Test mutating func importDoctype() throws {
    let other = try HTMLDocumentFixture(in: &tree)
    let imported = try tree.importNode(other.doctype, into: document, subtree: true)
    #expect(imported != other.doctype)
    #expect(tree.kind(of: imported) == .documentType)
    #expect(tree.name(of: imported) == "html")
    #expect(tree.nodeDocument(of: imported) == document)
    #expect(tree.parent(of: imported) == nil)
    #expect(tree.parent(of: other.doctype) == other.document)
  }

  // https://dom.spec.whatwg.org/#dom-document-importnode step 1. Not from
  // web-platform-tests.
  @Test mutating func importingADocumentThrows() {
    let other = tree.createDocument(language: .xml)
    #expect(throws: DOMError.notSupported) {
      try tree.importNode(other, into: document)
    }
  }

  // Element-tagName.html, "tagName should be updated when changing
  // ownerDocument (createDocument without prefix)"
  @Test mutating func importedElementTakesTheDocumentsCase() throws {
    let xml = tree.createDocument(language: .xml)
    let element = try tree.createElement(
      qualifiedName: "div", namespace: String.htmlNamespace, in: xml)
    #expect(tree.tagName(of: element) == "div")
    let imported = try tree.importNode(element, into: document, subtree: true)
    #expect(tree.tagName(of: imported) == "DIV")
  }

  // Not from web-platform-tests: cloning must not recurse once per level.
  @Test mutating func deepTreesDoNotOverflowTheStack() throws {
    let root = try tree.createElement("div", in: document)
    var parent = root
    for _ in 0..<200_000 {
      parent = try tree.append(tree.createElement("div", in: document), to: parent)
    }
    let copy = tree.clone(root, subtree: true)
    var depth = 0
    var node = tree.firstChild(of: copy)
    while let current = node {
      depth += 1
      node = tree.firstChild(of: current)
    }
    #expect(depth == 200_000)
  }
}
