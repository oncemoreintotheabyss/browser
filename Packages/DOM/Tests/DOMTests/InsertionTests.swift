import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/Node-insertBefore.html unless a test names another file. Each test
// carries the upstream test's name.
@Suite struct InsertionTests {
  var fixture: HTMLDocumentFixture
  var tree: DOMTree {
    get { fixture.tree }
    set { fixture.tree = newValue }
  }
  var document: NodeID { fixture.document }

  init() throws {
    fixture = try HTMLDocumentFixture()
  }

  mutating func expectHierarchyRequest(
    inserting node: NodeID,
    into parent: NodeID,
    before child: NodeID?
  ) {
    let before = tree.children(of: parent)
    #expect(throws: DOMError.hierarchyRequest) {
      try tree.insert(node, into: parent, before: child)
    }
    #expect(tree.children(of: parent) == before)
  }

  // "Calling insertBefore an a leaf node ... must throw HIERARCHY_REQUEST_ERR."
  @Test mutating func leafNodesRefuseChildren() throws {
    let leaves = [
      fixture.doctype,
      tree.createTextNode("Foo", in: document),
      tree.createComment("Foo", in: document),
      try tree.createProcessingInstruction(target: "foo", data: "bar", in: document),
    ]
    for leaf in leaves {
      expectHierarchyRequest(
        inserting: tree.createTextNode("fail", in: document), into: leaf, before: nil)
      expectHierarchyRequest(inserting: leaf, into: leaf, before: nil)
      expectHierarchyRequest(
        inserting: leaf,
        into: leaf,
        before: tree.createTextNode("child", in: document)
      )
    }
  }

  // "Calling insertBefore with an inclusive ancestor of the context object
  // must throw HIERARCHY_REQUEST_ERR."
  @Test mutating func inclusiveAncestorsCannotBeInserted() throws {
    let log = try tree.append(tree.createElement("div", in: document), to: fixture.body)
    expectHierarchyRequest(inserting: fixture.body, into: fixture.body, before: log)
    expectHierarchyRequest(inserting: fixture.documentElement, into: fixture.body, before: log)
    // pre-insertion-validation-hierarchy.js, "If node is a host-including
    // inclusive ancestor of parent, then throw a HierarchyRequestError
    // DOMException."
    expectHierarchyRequest(inserting: fixture.body, into: fixture.body, before: nil)
    expectHierarchyRequest(inserting: fixture.documentElement, into: fixture.body, before: nil)
  }

  // "Calling insertBefore with a reference child whose parent is not the
  // context node must throw a NotFoundError."
  @Test mutating func referenceChildMustBeAChildOfTheParent() throws {
    let first = try tree.createElement("div", in: document)
    let second = try tree.createElement("div", in: document)
    let third = try tree.createElement("div", in: document)
    #expect(throws: DOMError.notFound) {
      try tree.insert(second, into: first, before: third)
    }
  }

  // "If the context node is a document, inserting a document or text node
  // should throw a HierarchyRequestError."
  @Test mutating func documentsRefuseDocumentsAndText() throws {
    let other = tree.createDocument(language: .html)
    expectHierarchyRequest(inserting: other, into: document, before: fixture.documentElement)
    expectHierarchyRequest(
      inserting: tree.createTextNode("text", in: document),
      into: document,
      before: fixture.documentElement
    )
    expectHierarchyRequest(inserting: other, into: document, before: nil)
  }

  // "If the context node is a document, inserting a DocumentFragment that
  // contains a text node or too many elements should throw a
  // HierarchyRequestError."
  @Test mutating func documentsRefuseFragmentsWithTextOrTwoElements() throws {
    try tree.removeChild(fixture.documentElement, from: document)
    var fragment = tree.createDocumentFragment(in: document)
    try tree.append(tree.createElement("a", in: document), to: fragment)
    try tree.append(tree.createElement("b", in: document), to: fragment)
    expectHierarchyRequest(
      inserting: fragment, into: document, before: tree.firstChild(of: document))
    expectHierarchyRequest(inserting: fragment, into: document, before: nil)
    fragment = tree.createDocumentFragment(in: document)
    try tree.append(tree.createTextNode("text", in: document), to: fragment)
    expectHierarchyRequest(
      inserting: fragment, into: document, before: tree.firstChild(of: document))
    fragment = tree.createDocumentFragment(in: document)
    try tree.append(tree.createComment("comment", in: document), to: fragment)
    try tree.append(tree.createTextNode("text", in: document), to: fragment)
    expectHierarchyRequest(
      inserting: fragment, into: document, before: tree.firstChild(of: document))
  }

  // "If the context node is a document, inserting a DocumentFragment with an
  // element if there already is an element child should throw a
  // HierarchyRequestError." and "If the context node is a document, inserting
  // an element if there already is an element child should throw a
  // HierarchyRequestError."
  @Test mutating func documentsRefuseASecondElement() throws {
    let comment = try tree.append(tree.createComment("foo", in: document), to: document)
    #expect(tree.children(of: document) == [fixture.doctype, fixture.documentElement, comment])
    let fragment = tree.createDocumentFragment(in: document)
    try tree.append(tree.createElement("a", in: document), to: fragment)
    let element = try tree.createElement("a", in: document)
    for node in [fragment, element] {
      expectHierarchyRequest(inserting: node, into: document, before: fixture.doctype)
      expectHierarchyRequest(inserting: node, into: document, before: fixture.documentElement)
      expectHierarchyRequest(inserting: node, into: document, before: comment)
      expectHierarchyRequest(inserting: node, into: document, before: nil)
    }
  }

  // "If the context node is a document and a doctype is following the
  // reference child, inserting a DocumentFragment with an element should throw
  // a HierarchyRequestError." and its three siblings.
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
      expectHierarchyRequest(inserting: node, into: document, before: fixture.doctype)
      expectHierarchyRequest(inserting: node, into: document, before: comment)
    }
  }

  // "If the context node is a document, inserting a doctype if there already
  // is a doctype child should throw a HierarchyRequestError."
  @Test mutating func documentsRefuseASecondDoctype() throws {
    let comment = try tree.insert(
      tree.createComment("foo", in: document),
      into: document,
      before: tree.firstChild(of: document)
    )
    #expect(tree.children(of: document) == [comment, fixture.doctype, fixture.documentElement])
    let doctype = tree.createDocumentType(name: "html", in: document)
    expectHierarchyRequest(inserting: doctype, into: document, before: comment)
    expectHierarchyRequest(inserting: doctype, into: document, before: fixture.doctype)
    expectHierarchyRequest(inserting: doctype, into: document, before: fixture.documentElement)
    expectHierarchyRequest(inserting: doctype, into: document, before: nil)
  }

  // "If the context node is a document, inserting a doctype after the document
  // element should throw a HierarchyRequestError." and "If the context node is
  // a document with and element child, appending a doctype should throw a
  // HierarchyRequestError."
  @Test mutating func doctypesCannotFollowTheDocumentElement() throws {
    let comment = try tree.append(tree.createComment("foo", in: document), to: document)
    try tree.removeChild(fixture.doctype, from: document)
    #expect(tree.children(of: document) == [fixture.documentElement, comment])
    let doctype = tree.createDocumentType(name: "html", in: document)
    expectHierarchyRequest(inserting: doctype, into: document, before: comment)
    expectHierarchyRequest(inserting: doctype, into: document, before: nil)
    try tree.insert(doctype, into: document, before: fixture.documentElement)
    #expect(tree.children(of: document) == [doctype, fixture.documentElement, comment])
  }

  // "If the context node is a DocumentFragment, inserting a document or a
  // doctype should throw a HierarchyRequestError." and "If the context node is
  // an element, inserting a document or a doctype should throw a
  // HierarchyRequestError."
  @Test mutating func fragmentsAndElementsRefuseDocumentsAndDoctypes() throws {
    let other = tree.createDocument(language: .html)
    let doctype = tree.createDocumentType(name: "html", in: document)
    let parents = [
      tree.createDocumentFragment(in: document),
      try tree.createElement("div", in: document),
    ]
    for parent in parents {
      let child = try tree.append(tree.createElement("a", in: document), to: parent)
      expectHierarchyRequest(inserting: other, into: parent, before: child)
      expectHierarchyRequest(inserting: other, into: parent, before: nil)
      expectHierarchyRequest(inserting: doctype, into: parent, before: child)
      expectHierarchyRequest(inserting: doctype, into: parent, before: nil)
    }
  }

  // "Inserting a node before itself should not move the node"
  @Test mutating func insertingANodeBeforeItselfDoesNotMoveIt() throws {
    let parent = try tree.createElement("div", in: document)
    let first = try tree.append(tree.createElement("div", in: document), to: parent)
    let second = try tree.append(tree.createElement("div", in: document), to: parent)
    #expect(tree.children(of: parent) == [first, second])
    #expect(try tree.insert(first, into: parent, before: first) == first)
    #expect(tree.children(of: parent) == [first, second])
    #expect(try tree.insert(second, into: parent, before: second) == second)
    #expect(tree.children(of: parent) == [first, second])
  }

  // pre-insertion-validation-notfound.js, "Should check the 'parent' type
  // before checking whether 'child' is a child of 'parent'" through "Should
  // check whether 'child' is a child of 'parent' before checking whether 'node'
  // is of a type that can have a parent."
  @Test mutating func checksHappenInTheStandardsOrder() throws {
    let xml = tree.createDocument(language: .xml)
    let child = try tree.createElement("div", in: document)
    let node = try tree.createElement("div", in: document)
    let illegalParents = [
      tree.createDocumentType(name: "html", in: document),
      tree.createTextNode("text", in: document),
      try tree.createProcessingInstruction(target: "foo", data: "bar", in: xml),
      tree.createComment("comment", in: document),
      try tree.createCDATASection("data", in: xml),
    ]
    for parent in illegalParents {
      #expect(throws: DOMError.hierarchyRequest) {
        try tree.insert(node, into: parent, before: child)
      }
    }
    let parent = try tree.createElement("div", in: document)
    try tree.append(parent, to: node)
    #expect(throws: DOMError.hierarchyRequest) {
      try tree.insert(node, into: parent, before: child)
    }
    let orphan = try tree.createElement("div", in: document)
    #expect(throws: DOMError.notFound) {
      try tree.insert(tree.createDocument(language: .html), into: orphan, before: child)
    }
    #expect(throws: DOMError.notFound) {
      try tree.insert(tree.createTextNode("", in: document), into: xml, before: child)
    }
  }

  // Node-appendChild.html, "Appending a document", "Adopting an orphan", and
  // "Adopting a non-orphan"
  @Test mutating func appendAdoptsNodesFromOtherDocuments() throws {
    let other = try HTMLDocumentFixture(tree: tree)
    tree = other.tree
    expectHierarchyRequest(inserting: other.document, into: fixture.body, before: nil)
    let orphan = try tree.createElement("a", in: other.document)
    #expect(tree.nodeDocument(of: orphan) == other.document)
    try tree.append(orphan, to: fixture.body)
    #expect(tree.nodeDocument(of: orphan) == document)
    let child = try tree.createElement("b", in: other.document)
    let grandchild = try tree.append(tree.createTextNode("text", in: other.document), to: child)
    try tree.append(child, to: other.body)
    #expect(tree.nodeDocument(of: child) == other.document)
    try tree.append(child, to: fixture.body)
    #expect(tree.nodeDocument(of: child) == document)
    #expect(tree.nodeDocument(of: grandchild) == document)
    #expect(tree.children(of: other.body).isEmpty)
    #expect(tree.children(of: fixture.body) == [orphan, child])
  }

  // Not from web-platform-tests: what "insert" does with a fragment.
  // https://dom.spec.whatwg.org/#concept-node-insert
  @Test mutating func insertingAFragmentMovesItsChildren() throws {
    let fragment = tree.createDocumentFragment(in: document)
    let first = try tree.append(tree.createElement("a", in: document), to: fragment)
    let second = try tree.append(tree.createTextNode("b", in: document), to: fragment)
    let third = try tree.append(tree.createComment("c", in: document), to: fragment)
    let existing = try tree.append(tree.createElement("p", in: document), to: fixture.body)
    #expect(try tree.insert(fragment, into: fixture.body, before: existing) == fragment)
    #expect(tree.children(of: fixture.body) == [first, second, third, existing])
    #expect(tree.children(of: fragment).isEmpty)
    #expect(tree.parent(of: fragment) == nil)
    #expect(tree.parent(of: second) == fixture.body)
    try tree.append(fragment, to: fixture.body)
    #expect(tree.children(of: fixture.body) == [first, second, third, existing])
  }

  // Not from web-platform-tests: moving within one parent.
  @Test mutating func insertMovesANodeThatAlreadyHasAParent() throws {
    let parent = try tree.createElement("div", in: document)
    let first = try tree.append(tree.createElement("a", in: document), to: parent)
    let second = try tree.append(tree.createElement("b", in: document), to: parent)
    let third = try tree.append(tree.createElement("c", in: document), to: parent)
    try tree.insert(third, into: parent, before: first)
    #expect(tree.children(of: parent) == [third, first, second])
    try tree.append(third, to: parent)
    #expect(tree.children(of: parent) == [first, second, third])
    try tree.insert(first, into: parent, before: second)
    #expect(tree.children(of: parent) == [first, second, third])
    try tree.insert(first, into: parent, before: third)
    #expect(tree.children(of: parent) == [second, first, third])
    #expect(tree.firstChild(of: parent) == second)
    #expect(tree.lastChild(of: parent) == third)
    #expect(tree.previousSibling(of: second) == nil)
    #expect(tree.nextSibling(of: second) == first)
    #expect(tree.previousSibling(of: first) == second)
    #expect(tree.nextSibling(of: third) == nil)
  }
}
