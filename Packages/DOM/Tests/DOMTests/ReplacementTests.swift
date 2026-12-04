import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/Node-replaceChild.html unless a test names another file. Each test
// carries the upstream test's name.
@Suite struct ReplacementTests {
  var tree = DOMTree()
  let fixture: HTMLDocumentFixture
  var document: NodeID { fixture.document }

  init() throws {
    fixture = try HTMLDocumentFixture(in: &tree)
  }

  mutating func makeDiv() throws -> NodeID {
    try tree.createElement("div", in: document)
  }

  mutating func expectHierarchyRequest(
    replacing child: NodeID,
    with node: NodeID,
    in parent: NodeID
  ) {
    let before = tree.children(of: parent)
    #expect(throws: DOMError.hierarchyRequest) {
      try tree.replaceChild(child, with: node, in: parent)
    }
    #expect(tree.children(of: parent) == before)
  }

  // "If child's parent is not the context node, a NotFoundError exception
  // should be thrown"
  @Test mutating func childMustBeAChildOfTheParent() throws {
    let parent = try makeDiv()
    let node = try makeDiv()
    let child = try makeDiv()
    #expect(throws: DOMError.notFound) {
      try tree.replaceChild(child, with: node, in: parent)
    }
    let other = try makeDiv()
    try tree.append(node, to: other)
    #expect(throws: DOMError.notFound) {
      try tree.replaceChild(child, with: node, in: parent)
    }
    #expect(throws: DOMError.notFound) {
      try tree.replaceChild(parent, with: node, in: parent)
    }
  }

  // "If the context node is not a node that can contain children, a
  // HierarchyRequestError exception should be thrown"
  @Test mutating func leafNodesRefuseReplacement() throws {
    let xml = tree.createDocument(language: .xml)
    let leaves = [
      tree.createDocumentType(name: "html", in: document),
      tree.createTextNode("text", in: document),
      try tree.createProcessingInstruction(target: "foo", data: "bar", in: xml),
      tree.createComment("comment", in: document),
      try tree.createCDATASection("data", in: xml),
    ]
    let node = try makeDiv()
    let child = try makeDiv()
    for leaf in leaves {
      expectHierarchyRequest(replacing: child, with: node, in: leaf)
    }
  }

  // "If node is an inclusive ancestor of the context node, a
  // HierarchyRequestError should be thrown."
  @Test mutating func inclusiveAncestorsCannotReplace() throws {
    let parent = try makeDiv()
    let child = try makeDiv()
    expectHierarchyRequest(replacing: parent, with: parent, in: parent)
    try tree.append(child, to: parent)
    expectHierarchyRequest(replacing: child, with: parent, in: parent)
    let grandparent = try makeDiv()
    try tree.append(parent, to: grandparent)
    expectHierarchyRequest(replacing: child, with: grandparent, in: parent)
  }

  // "If the context node is a document, inserting a document or text node
  // should throw a HierarchyRequestError."
  @Test mutating func documentsRefuseDocumentsAndText() {
    let other = tree.createDocument(language: .html)
    expectHierarchyRequest(replacing: fixture.documentElement, with: other, in: document)
    expectHierarchyRequest(
      replacing: fixture.documentElement,
      with: tree.createTextNode("text", in: document),
      in: document
    )
  }

  // "If the context node is a document, inserting a DocumentFragment that
  // contains a text node or too many elements should throw a
  // HierarchyRequestError." and "If the context node is a document (without
  // element children), inserting a DocumentFragment that contains multiple
  // elements should throw a HierarchyRequestError."
  @Test mutating func documentsRefuseFragmentsWithTextOrTwoElements() throws {
    var fragment = tree.createDocumentFragment(in: document)
    try tree.append(tree.createElement("a", in: document), to: fragment)
    try tree.append(tree.createElement("b", in: document), to: fragment)
    expectHierarchyRequest(replacing: fixture.documentElement, with: fragment, in: document)
    let twoElements = fragment
    fragment = tree.createDocumentFragment(in: document)
    try tree.append(tree.createTextNode("text", in: document), to: fragment)
    expectHierarchyRequest(replacing: fixture.documentElement, with: fragment, in: document)
    fragment = tree.createDocumentFragment(in: document)
    try tree.append(tree.createComment("comment", in: document), to: fragment)
    try tree.append(tree.createTextNode("text", in: document), to: fragment)
    expectHierarchyRequest(replacing: fixture.documentElement, with: fragment, in: document)
    try tree.removeChild(fixture.documentElement, from: document)
    expectHierarchyRequest(replacing: fixture.doctype, with: twoElements, in: document)
  }

  // "If the context node is a document, inserting a DocumentFragment with an
  // element if there already is an element child should throw a
  // HierarchyRequestError." and "If the context node is a document, inserting
  // an element if there already is an element child should throw a
  // HierarchyRequestError."
  @Test mutating func documentsRefuseASecondElement() throws {
    let comment = try tree.append(tree.createComment("foo", in: document), to: document)
    let fragment = tree.createDocumentFragment(in: document)
    try tree.append(tree.createElement("a", in: document), to: fragment)
    let element = try tree.createElement("a", in: document)
    for node in [fragment, element] {
      expectHierarchyRequest(replacing: comment, with: node, in: document)
      expectHierarchyRequest(replacing: fixture.doctype, with: node, in: document)
    }
  }

  // "If the context node is a document, inserting a DocumentFragment with an
  // element before the doctype should throw a HierarchyRequestError." and "If
  // the context node is a document, inserting an element before the doctype
  // should throw a HierarchyRequestError."
  @Test mutating func elementsCannotPrecedeTheDoctype() throws {
    let comment = try tree.insert(
      tree.createComment("foo", in: document),
      into: document,
      before: tree.firstChild(of: document)
    )
    try tree.removeChild(fixture.documentElement, from: document)
    #expect(tree.children(of: document) == [comment, fixture.doctype])
    let fragment = tree.createDocumentFragment(in: document)
    try tree.append(tree.createElement("a", in: document), to: fragment)
    let element = try tree.createElement("a", in: document)
    for node in [fragment, element] {
      expectHierarchyRequest(replacing: comment, with: node, in: document)
    }
  }

  // "If the context node is a document, inserting a doctype if there already
  // is a doctype child should throw a HierarchyRequestError." and "If the
  // context node is a document, inserting a doctype after the document element
  // should throw a HierarchyRequestError."
  @Test mutating func doctypeRules() throws {
    let before = try tree.insert(
      tree.createComment("foo", in: document),
      into: document,
      before: tree.firstChild(of: document)
    )
    let doctype = tree.createDocumentType(name: "html", in: document)
    expectHierarchyRequest(replacing: before, with: doctype, in: document)
    expectHierarchyRequest(replacing: fixture.documentElement, with: doctype, in: document)
    let after = try tree.append(tree.createComment("foo", in: document), to: document)
    try tree.removeChild(fixture.doctype, from: document)
    expectHierarchyRequest(replacing: after, with: doctype, in: document)
  }

  // "If the context node is a DocumentFragment, inserting a document or a
  // doctype should throw a HierarchyRequestError." and "If the context node is
  // an element, inserting a document or a doctype should throw a
  // HierarchyRequestError."
  @Test mutating func fragmentsAndElementsRefuseDocumentsAndDoctypes() throws {
    let other = tree.createDocument(language: .html)
    let doctype = tree.createDocumentType(name: "html", in: document)
    for parent in [tree.createDocumentFragment(in: document), try makeDiv()] {
      let child = try tree.append(tree.createElement("a", in: document), to: parent)
      expectHierarchyRequest(replacing: child, with: other, in: parent)
      expectHierarchyRequest(replacing: child, with: doctype, in: parent)
    }
  }

  // "Replacing a node with its next sibling should work (2 children)" and
  // "... (4 children)"
  @Test mutating func replacingANodeWithItsNextSibling() throws {
    let parent = try makeDiv()
    let first = try tree.append(makeDiv(), to: parent)
    let second = try tree.append(makeDiv(), to: parent)
    #expect(try tree.replaceChild(first, with: second, in: parent) == first)
    #expect(tree.children(of: parent) == [second])
    #expect(tree.parent(of: first) == nil)

    let third = try tree.append(makeDiv(), to: parent)
    let fourth = try tree.append(makeDiv(), to: parent)
    let fifth = try tree.append(makeDiv(), to: parent)
    #expect(tree.children(of: parent) == [second, third, fourth, fifth])
    #expect(try tree.replaceChild(third, with: fourth, in: parent) == third)
    #expect(tree.children(of: parent) == [second, fourth, fifth])
  }

  // "Replacing a node with itself should not move the node"
  @Test mutating func replacingANodeWithItself() throws {
    let parent = try makeDiv()
    let first = try tree.append(makeDiv(), to: parent)
    let second = try tree.append(makeDiv(), to: parent)
    #expect(try tree.replaceChild(first, with: first, in: parent) == first)
    #expect(tree.children(of: parent) == [first, second])
    #expect(try tree.replaceChild(second, with: second, in: parent) == second)
    #expect(tree.children(of: parent) == [first, second])
  }

  // "If the context node is a document, inserting a new doctype should work."
  @Test mutating func replacingTheDoctype() throws {
    let other = try HTMLDocumentFixture(in: &tree)
    try tree.replaceChild(fixture.doctype, with: other.doctype, in: document)
    #expect(tree.children(of: document) == [other.doctype, fixture.documentElement])
    #expect(tree.children(of: other.document) == [other.documentElement])
    #expect(tree.parent(of: fixture.doctype) == nil)
    #expect(tree.nodeDocument(of: fixture.doctype) == document)
    #expect(tree.parent(of: other.doctype) == document)
    #expect(tree.nodeDocument(of: other.doctype) == document)
  }

  // "Replacing the document element with a DocumentFragment containing a
  // single element should work.", "... a single element and comments should
  // work.", and "Replacing the document element with a single element should
  // work."
  @Test mutating func replacingTheDocumentElement() throws {
    let fragment = tree.createDocumentFragment(in: document)
    let first = try tree.append(tree.createComment("a", in: document), to: fragment)
    let second = try tree.append(tree.createElement("b", in: document), to: fragment)
    let third = try tree.append(tree.createComment("c", in: document), to: fragment)
    #expect(
      try tree.replaceChild(fixture.documentElement, with: fragment, in: document)
        == fixture.documentElement
    )
    #expect(tree.children(of: document) == [fixture.doctype, first, second, third])
    let element = try tree.createElement("a", in: document)
    #expect(try tree.replaceChild(second, with: element, in: document) == second)
    #expect(tree.children(of: document) == [fixture.doctype, first, element, third])
  }

  // ParentNode-replaceChildren.html, "... without any argument, on a parent
  // having no child.", "... with only one element as an argument, on a parent
  // having no child.", and "... without any argument, on a parent having a
  // child."
  @Test mutating func replaceChildrenOfElementsAndFragments() throws {
    for parent in [try makeDiv(), tree.createDocumentFragment(in: document)] {
      try tree.replaceChildren(of: parent, with: nil)
      #expect(tree.children(of: parent).isEmpty)
      let element = try tree.createElement("x", in: document)
      try tree.replaceChildren(of: parent, with: element)
      #expect(tree.children(of: parent) == [element])
      try tree.replaceChildren(of: parent, with: nil)
      #expect(tree.children(of: parent).isEmpty)
      #expect(tree.parent(of: element) == nil)
    }
  }

  // ParentNode-replaceChildren.html, "Document.replaceChildren() with an
  // element, replacing an existing doctype and element."
  @Test mutating func replaceChildrenOfADocument() throws {
    let element = try tree.createElement("a", in: document)
    try tree.replaceChildren(of: document, with: element)
    #expect(tree.children(of: document) == [element])
    #expect(tree.parent(of: fixture.doctype) == nil)
    #expect(tree.parent(of: fixture.documentElement) == nil)
  }

  // pre-insertion-validation-hierarchy.js with replaceChildren, "If node is a
  // DocumentFragment with multiple elements and parent is a document, then
  // throw a HierarchyRequestError DOMException." and "If node is a Text node
  // and parent is a document, then throw a HierarchyRequestError DOMException."
  @Test mutating func replaceChildrenChecksValidityFirst() throws {
    let fragment = tree.createDocumentFragment(in: document)
    try tree.append(tree.createElement("a", in: document), to: fragment)
    try tree.append(tree.createElement("b", in: document), to: fragment)
    let text = tree.createTextNode("text", in: document)
    for node in [fragment, text, fixture.body] {
      #expect(throws: DOMError.hierarchyRequest) {
        try tree.replaceChildren(of: node == fixture.body ? fixture.body : document, with: node)
      }
    }
    #expect(tree.children(of: document) == [fixture.doctype, fixture.documentElement])
  }
}
