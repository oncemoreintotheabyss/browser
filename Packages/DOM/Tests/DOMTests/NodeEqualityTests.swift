import Infra
import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/Node-isEqualNode.html and dom/nodes/Node-isSameNode.html. Each
// test carries the upstream test's name.
@Suite struct NodeEqualityTests {
  var tree = DOMTree()
  let document: NodeID

  init() {
    document = tree.createDocument(language: .html)
  }

  // "doctypes should be compared on name, public ID, and system ID"
  @Test mutating func doctypes() {
    func doctype(_ name: String, _ publicID: String, _ systemID: String) -> NodeID {
      tree.createDocumentType(name: name, publicID: publicID, systemID: systemID, in: document)
    }
    let first = doctype("qualifiedName", "publicId", "systemId")
    let second = doctype("qualifiedName", "publicId", "systemId")
    let otherName = doctype("qualifiedName2", "publicId", "systemId")
    let otherPublicID = doctype("qualifiedName", "publicId2", "systemId")
    let otherSystemID = doctype("qualifiedName", "publicId", "systemId3")
    #expect(tree.isEqualNode(first, to: first))
    #expect(tree.isEqualNode(first, to: second))
    #expect(!tree.isEqualNode(first, to: otherName))
    #expect(!tree.isEqualNode(first, to: otherPublicID))
    #expect(!tree.isEqualNode(first, to: otherSystemID))
  }

  // "elements should be compared on namespace, namespace prefix, local name,
  // and number of attributes"
  @Test mutating func elements() throws {
    func element(_ namespace: String, _ qualifiedName: String) throws -> NodeID {
      try tree.createElement(qualifiedName: qualifiedName, namespace: namespace, in: document)
    }
    let first = try element("namespace", "prefix:localName")
    let second = try element("namespace", "prefix:localName")
    let otherNamespace = try element("namespace2", "prefix:localName")
    let otherPrefix = try element("namespace", "prefix2:localName")
    let otherLocalName = try element("namespace", "prefix:localName2")
    let withAttribute = try element("namespace", "prefix:localName")
    try tree.setAttribute("foo", "bar", on: withAttribute)
    #expect(tree.isEqualNode(first, to: first))
    #expect(tree.isEqualNode(first, to: second))
    #expect(!tree.isEqualNode(first, to: otherNamespace))
    #expect(!tree.isEqualNode(first, to: otherPrefix))
    #expect(!tree.isEqualNode(first, to: otherLocalName))
    #expect(!tree.isEqualNode(first, to: withAttribute))
  }

  // "elements should be compared on attribute namespace, local name, and value"
  @Test mutating func elementAttributes() throws {
    func element(_ namespace: String, _ qualifiedName: String, _ value: String) throws -> NodeID {
      let element = try tree.createElement("element", in: document)
      try tree.setAttribute(
        qualifiedName: qualifiedName,
        namespace: namespace,
        value: value,
        on: element
      )
      return element
    }
    let first = try element("namespace", "prefix:localName", "value")
    let second = try element("namespace", "prefix:localName", "value")
    let otherNamespace = try element("namespace2", "prefix:localName", "value")
    let otherPrefix = try element("namespace", "prefix2:localName", "value")
    let otherLocalName = try element("namespace", "prefix:localName2", "value")
    let otherValue = try element("namespace", "prefix:localName", "value2")
    #expect(tree.isEqualNode(first, to: first))
    #expect(tree.isEqualNode(first, to: second))
    #expect(!tree.isEqualNode(first, to: otherNamespace))
    #expect(tree.isEqualNode(first, to: otherPrefix))
    #expect(!tree.isEqualNode(first, to: otherLocalName))
    #expect(!tree.isEqualNode(first, to: otherValue))
  }

  // Attributes are compared as a set: the same attributes in another order are
  // equal.
  @Test mutating func attributeOrderDoesNotMatter() throws {
    let first = try tree.createElement("div", in: document)
    try tree.setAttribute("a", "1", on: first)
    try tree.setAttribute("b", "2", on: first)
    let second = try tree.createElement("div", in: document)
    try tree.setAttribute("b", "2", on: second)
    try tree.setAttribute("a", "1", on: second)
    #expect(tree.isEqualNode(first, to: second))
  }

  // "processing instructions should be compared on target and data"
  @Test mutating func processingInstructions() {
    let first = tree.createProcessingInstruction(
      uncheckedTarget: "target", data: "data", in: document)
    let second = tree.createProcessingInstruction(
      uncheckedTarget: "target", data: "data", in: document)
    let otherTarget = tree.createProcessingInstruction(
      uncheckedTarget: "target2",
      data: "data",
      in: document
    )
    let otherData = tree.createProcessingInstruction(
      uncheckedTarget: "target",
      data: "data2",
      in: document
    )
    #expect(tree.isEqualNode(first, to: first))
    #expect(tree.isEqualNode(first, to: second))
    #expect(!tree.isEqualNode(first, to: otherTarget))
    #expect(!tree.isEqualNode(first, to: otherData))
  }

  // "text nodes should be compared on data", "comments should be compared on
  // data"
  @Test mutating func textAndComments() {
    let text = tree.createTextNode("data", in: document)
    let sameText = tree.createTextNode("data", in: document)
    let otherText = tree.createTextNode("data2", in: document)
    let comment = tree.createComment("data", in: document)
    let sameComment = tree.createComment("data", in: document)
    let otherComment = tree.createComment("data2", in: document)
    #expect(tree.isEqualNode(text, to: sameText))
    #expect(!tree.isEqualNode(text, to: otherText))
    #expect(tree.isEqualNode(comment, to: sameComment))
    #expect(!tree.isEqualNode(comment, to: otherComment))
    #expect(!tree.isEqualNode(text, to: comment))
  }

  // "document fragments should not be compared based on properties",
  // "documents should not be compared based on properties"
  @Test mutating func fragmentsAndDocuments() {
    let first = tree.createDocumentFragment(in: document)
    let second = tree.createDocumentFragment(in: document)
    #expect(tree.isEqualNode(first, to: second))
    let xml = tree.createDocument(language: .xml)
    let otherXML = tree.createDocument(language: .xml)
    #expect(tree.isEqualNode(xml, to: otherXML))
  }

  // "documents should not be compared based on properties": default HTML
  // documents, created different ways
  @Test mutating func documentsCreatedDifferentWays() throws {
    let fixture = try HTMLDocumentFixture(in: &tree)
    let other = tree.createDocument(language: .xml)
    let doctype = tree.createDocumentType(name: "html", in: other)
    let html = tree.createElement(localName: "html", namespace: String.htmlNamespace, in: other)
    let head = tree.createElement(localName: "head", namespace: String.htmlNamespace, in: other)
    let title = tree.createElement(localName: "title", namespace: String.htmlNamespace, in: other)
    let text = tree.createTextNode("title", in: other)
    let body = tree.createElement(localName: "body", namespace: String.htmlNamespace, in: other)
    try tree.append(doctype, to: other)
    try tree.append(html, to: other)
    try tree.append(head, to: html)
    try tree.append(title, to: head)
    try tree.append(text, to: title)
    try tree.append(body, to: html)
    #expect(tree.isEqualNode(fixture.document, to: other))
    try tree.append(tree.createComment("data", in: other), to: body)
    #expect(!tree.isEqualNode(fixture.document, to: other))
  }

  // "node equality testing should test descendant equality too"
  @Test mutating func descendants() throws {
    let first = try tree.createElement("foo", in: document)
    let second = try tree.createElement("foo", in: document)
    try tree.append(tree.createComment("data", in: document), to: first)
    #expect(!tree.isEqualNode(first, to: second))
    try tree.append(tree.createComment("data", in: document), to: second)
    #expect(tree.isEqualNode(first, to: second))
  }

  // Differences below the first level count too, and so do siblings that
  // follow an equal subtree.
  @Test mutating func grandchildrenAndLaterSiblings() throws {
    func parentWithChild() throws -> (parent: NodeID, child: NodeID) {
      let parent = try tree.createElement("foo", in: document)
      let child = try tree.createElement("bar", in: document)
      try tree.append(child, to: parent)
      return (parent, child)
    }
    let first = try parentWithChild()
    let second = try parentWithChild()
    try tree.append(tree.createTextNode("x", in: document), to: first.child)
    #expect(!tree.isEqualNode(first.parent, to: second.parent))
    try tree.append(tree.createTextNode("x", in: document), to: second.child)
    #expect(tree.isEqualNode(first.parent, to: second.parent))
    try tree.append(tree.createTextNode("y", in: document), to: first.parent)
    try tree.append(tree.createTextNode("z", in: document), to: second.parent)
    #expect(!tree.isEqualNode(first.parent, to: second.parent))
  }

  // Attr nodes are compared on namespace, local name, and value.
  @Test mutating func attributeNodes() throws {
    let first = try tree.createAttribute(qualifiedName: "p:name", namespace: "ns", in: document)
    let otherPrefix = try tree.createAttribute(
      qualifiedName: "q:name", namespace: "ns", in: document)
    let otherValue = try tree.createAttribute(
      qualifiedName: "p:name", namespace: "ns", in: document)
    tree.setValue("x", of: otherValue)
    #expect(tree.isEqualNode(first, to: otherPrefix))
    #expect(!tree.isEqualNode(first, to: otherValue))
  }

  // Node-isSameNode.html: "doctypes should be compared on reference", and the
  // same for every kind.
  @Test mutating func isSameNode() throws {
    let first = try tree.createElement("element", in: document)
    let second = try tree.createElement("element", in: document)
    #expect(tree.isSameNode(first, as: first))
    #expect(!tree.isSameNode(first, as: second))
    #expect(!tree.isSameNode(first, as: nil))
  }
}
