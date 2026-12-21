import Infra
import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/Node-lookupNamespaceURI.html and dom/nodes/Node-lookupPrefix.xhtml.
// Upstream runs each check as its own test, named in the comments here.
@Suite struct NamespaceLookupTests {
  var tree = DOMTree()
  let fixture: HTMLDocumentFixture

  init() throws {
    fixture = try HTMLDocumentFixture(in: &tree)
  }

  // "DocumentFragment should have null namespace, prefix …" and "DocumentFragment
  // is in default namespace, prefix …", and the same for DocumentType.
  @Test mutating func fragmentsAndDoctypesHaveNoNamespaces() {
    let fragment = tree.createDocumentFragment(in: fixture.document)
    for node in [fragment, fixture.doctype] {
      for prefix in [nil, "", "foo", "xml", "xmlns"] {
        #expect(tree.lookupNamespaceURI(prefix, of: node) == nil)
      }
      #expect(tree.isDefaultNamespace(nil, of: node))
      #expect(tree.isDefaultNamespace("", of: node))
      #expect(!tree.isDefaultNamespace("foo", of: node))
      #expect(!tree.isDefaultNamespace("xmlns", of: node))
    }
  }

  // "Element should have null namespace, prefix null" through "baz namespace
  // is default", then the comment and the child element under it.
  @Test mutating func elementsAndWhatTheyContain() throws {
    let element = try tree.createElement(
      qualifiedName: "prefix:elem",
      namespace: "fooNamespace",
      in: fixture.document
    )
    try tree.setAttribute("bar", "value", on: element)
    #expect(tree.lookupNamespaceURI(nil, of: element) == nil)
    #expect(tree.lookupNamespaceURI("", of: element) == nil)
    #expect(tree.lookupNamespaceURI("fooNamespace", of: element) == nil)
    #expect(tree.lookupNamespaceURI("xml", of: element) == String.xmlNamespace)
    #expect(tree.lookupNamespaceURI("xmlns", of: element) == String.xmlnsNamespace)
    #expect(tree.lookupNamespaceURI("prefix", of: element) == "fooNamespace")
    #expect(tree.isDefaultNamespace(nil, of: element))
    #expect(tree.isDefaultNamespace("", of: element))
    #expect(!tree.isDefaultNamespace("fooNamespace", of: element))
    #expect(!tree.isDefaultNamespace(String.xmlnsNamespace, of: element))

    try declareBarAndBaz(on: element)
    #expect(tree.lookupNamespaceURI(nil, of: element) == "bazURI")
    #expect(tree.lookupNamespaceURI("", of: element) == "bazURI")
    #expect(tree.lookupNamespaceURI("xmlns", of: element) == String.xmlnsNamespace)
    #expect(tree.lookupNamespaceURI("bar", of: element) == "barURI")
    #expect(!tree.isDefaultNamespace(nil, of: element))
    #expect(!tree.isDefaultNamespace("", of: element))
    #expect(!tree.isDefaultNamespace("barURI", of: element))
    #expect(tree.isDefaultNamespace("bazURI", of: element))

    let comment = tree.createComment("comment", in: fixture.document)
    try tree.append(comment, to: element)
    #expect(tree.lookupNamespaceURI(nil, of: comment) == "bazURI")
    #expect(tree.lookupNamespaceURI("", of: comment) == "bazURI")
    #expect(tree.lookupNamespaceURI("prefix", of: comment) == "fooNamespace")
    #expect(tree.lookupNamespaceURI("bar", of: comment) == "barURI")
    #expect(!tree.isDefaultNamespace(nil, of: comment))
    #expect(!tree.isDefaultNamespace("fooNamespace", of: comment))
    #expect(!tree.isDefaultNamespace("barURI", of: comment))
    #expect(tree.isDefaultNamespace("bazURI", of: comment))

    let child = try tree.createElement(
      qualifiedName: "childElem",
      namespace: "childNamespace",
      in: fixture.document
    )
    try tree.append(child, to: element)
    #expect(tree.lookupNamespaceURI(nil, of: child) == "childNamespace")
    #expect(tree.lookupNamespaceURI("", of: child) == "childNamespace")
    #expect(tree.lookupNamespaceURI("xmlns", of: child) == String.xmlnsNamespace)
    #expect(tree.lookupNamespaceURI("prefix", of: child) == "fooNamespace")
    #expect(!tree.isDefaultNamespace(nil, of: child))
    #expect(!tree.isDefaultNamespace("bazURI", of: child))
    #expect(tree.isDefaultNamespace("childNamespace", of: child))
  }

  // "Document should have xhtml namespace, prefix null" through "For document,
  // xhtml namespace is default".
  @Test mutating func documents() throws {
    try declareBarAndBaz(on: fixture.documentElement)
    let document = fixture.document
    #expect(tree.lookupNamespaceURI(nil, of: document) == String.htmlNamespace)
    #expect(tree.lookupNamespaceURI("", of: document) == String.htmlNamespace)
    #expect(tree.lookupNamespaceURI("prefix", of: document) == nil)
    #expect(tree.lookupNamespaceURI("bar", of: document) == "barURI")
    #expect(!tree.isDefaultNamespace(nil, of: document))
    #expect(!tree.isDefaultNamespace("bazURI", of: document))
    #expect(tree.isDefaultNamespace(String.htmlNamespace, of: document))

    // "Document without documentElement has no namespace URI matching …"
    let empty = tree.createDocument(language: .xml)
    #expect(tree.lookupNamespaceURI("xml", of: empty) == nil)
    #expect(tree.lookupNamespaceURI("xmlns", of: empty) == nil)

    // "Comment does not have bar namespace"
    let comment = tree.createComment("comment", in: document)
    try tree.append(comment, to: document)
    #expect(tree.lookupNamespaceURI("bar", of: comment) == nil)
  }

  // "Disconnected Attr has no namespace URI matching …", "Connected Attr …"
  @Test mutating func attributes() throws {
    let attribute = try tree.createAttribute("foo", in: fixture.document)
    #expect(tree.lookupNamespaceURI("xml", of: attribute) == nil)
    #expect(tree.lookupNamespaceURI("xmlns", of: attribute) == nil)
    try tree.setAttributeNode(attribute, on: fixture.body)
    #expect(tree.lookupNamespaceURI("xml", of: attribute) == String.xmlNamespace)
    #expect(tree.lookupNamespaceURI("xmlns", of: attribute) == String.xmlnsNamespace)
  }

  // Node-lookupPrefix.xhtml, built by hand: <html xmlns:x="test"> holding
  // <body xmlns:s="test"> holding <x xmlns:t="test"> holding a comment, a
  // processing instruction, text, and an empty <x/>.
  @Test mutating func lookupPrefix() throws {
    let document = tree.createDocument(language: .xml)
    let html = try xhtmlElement("html", declaring: "x", in: document)
    let body = try xhtmlElement("body", declaring: "s", in: document)
    let outerX = try xhtmlElement("x", declaring: "t", in: document)
    try tree.append(html, to: document)
    try tree.append(body, to: html)
    try tree.append(outerX, to: body)
    let comment = tree.createComment("comment", in: document)
    let instruction = tree.createProcessingInstruction(
      uncheckedTarget: "test", data: "test", in: document)
    let text = tree.createTextNode("TEST", in: document)
    let empty = tree.createElement(localName: "x", namespace: String.htmlNamespace, in: document)
    for child in [comment, instruction, text, empty] {
      try tree.append(child, to: outerX)
    }

    #expect(tree.lookupPrefix("test", of: document) == "x")
    #expect(tree.lookupPrefix(nil, of: document) == nil)
    #expect(tree.lookupPrefix(String.htmlNamespace, of: outerX) == nil)
    #expect(tree.lookupPrefix("something", of: outerX) == nil)
    #expect(tree.lookupPrefix(nil, of: outerX) == nil)
    #expect(tree.lookupPrefix("test", of: outerX) == "t")
    #expect(tree.lookupPrefix("test", of: body) == "s")
    for child in [comment, instruction, text, empty] {
      #expect(tree.lookupPrefix("test", of: child) == "t")
    }
  }

  /// Adds `xmlns:bar="barURI"` and `xmlns="bazURI"` to `element`.
  private mutating func declareBarAndBaz(on element: NodeID) throws {
    try tree.setAttribute(
      qualifiedName: "xmlns:bar",
      namespace: String.xmlnsNamespace,
      value: "barURI",
      on: element
    )
    try tree.setAttribute(
      qualifiedName: "xmlns", namespace: String.xmlnsNamespace, value: "bazURI", on: element)
  }

  /// An XHTML element that binds `prefix` to "test".
  private mutating func xhtmlElement(
    _ localName: String,
    declaring prefix: String,
    in document: NodeID
  ) throws -> NodeID {
    let element = tree.createElement(
      localName: localName, namespace: String.htmlNamespace, in: document)
    try tree.setAttribute(
      qualifiedName: "xmlns:\(prefix)",
      namespace: String.xmlnsNamespace,
      value: "test",
      on: element
    )
    return element
  }
}
