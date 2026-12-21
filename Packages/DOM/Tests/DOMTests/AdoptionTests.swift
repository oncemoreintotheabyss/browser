import Infra
import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/Document-adoptNode.html. Each test carries the upstream test's name.
@Suite struct AdoptionTests {
  var tree = DOMTree()
  let fixture: HTMLDocumentFixture
  var document: NodeID { fixture.document }

  init() throws {
    fixture = try HTMLDocumentFixture(in: &tree)
  }

  // "Adopting an Element called 'x<' should work."
  @Test mutating func adoptingAnElementInTheTree() throws {
    let element = tree.createElement(localName: "x<", namespace: String.htmlNamespace, in: document)
    let child = try tree.append(tree.createTextNode("text", in: document), to: element)
    try tree.append(element, to: fixture.body)
    #expect(try tree.adopt(element, into: document) == element)
    #expect(tree.parent(of: element) == nil)
    #expect(tree.firstChild(of: element) == child)
    #expect(tree.nodeDocument(of: element) == document)
    #expect(tree.nodeDocument(of: child) == document)
    let other = tree.createDocument(language: .xml)
    #expect(try tree.adopt(element, into: other) == element)
    #expect(tree.parent(of: element) == nil)
    #expect(tree.firstChild(of: element) == child)
    #expect(tree.nodeDocument(of: element) == other)
    #expect(tree.nodeDocument(of: child) == other)
  }

  // "Adopting an Element called ':good:times:' should work."
  @Test mutating func adoptingAnOrphanElement() throws {
    let element = try tree.createElement(":good:times:", in: document)
    #expect(try tree.adopt(element, into: document) == element)
    let other = tree.createDocument(language: .xml)
    #expect(try tree.adopt(element, into: other) == element)
    #expect(tree.parent(of: element) == nil)
    #expect(tree.nodeDocument(of: element) == other)
  }

  // "Explicitly adopting a DocumentType should work."
  @Test mutating func adoptingADoctype() throws {
    #expect(tree.parent(of: fixture.doctype) == document)
    #expect(try tree.adopt(fixture.doctype, into: document) == fixture.doctype)
    #expect(tree.parent(of: fixture.doctype) == nil)
    #expect(tree.nodeDocument(of: fixture.doctype) == document)
  }

  // "Adopting a Document should throw."
  @Test mutating func adoptingADocumentThrows() {
    let other = tree.createDocument(language: .xml)
    #expect(throws: DOMError.notSupported) {
      try tree.adopt(other, into: document)
    }
  }

  // Element-tagName.html, "tagName should be updated when changing
  // ownerDocument (createDocument without prefix)" and "... (createDocument
  // with prefix)", with adoption standing in for importNode.
  @Test mutating func tagNameFollowsTheNodeDocument() throws {
    let xml = tree.createDocument(language: .xml)
    for (qualifiedName, uppercased) in [("div", "DIV"), ("foo:div", "FOO:DIV")] {
      let element = try tree.createElement(
        qualifiedName: qualifiedName,
        namespace: String.htmlNamespace,
        in: xml
      )
      #expect(tree.tagName(of: element) == qualifiedName)
      try tree.adopt(element, into: document)
      #expect(tree.tagName(of: element) == uppercased)
    }
  }

  // Not from wpt: like the creation methods, adoption takes any node to mean
  // its node document.
  @Test mutating func adoptingIntoANodeMeansItsDocument() throws {
    let other = tree.createDocument(language: .html)
    let element = try tree.createElement("div", in: document)
    let template = try tree.createElement("template", in: document)
    let otherElement = try tree.createElement("p", in: other)
    try tree.adopt(element, into: otherElement)
    try tree.adopt(template, into: otherElement)
    #expect(tree.nodeDocument(of: element) == other)
    #expect(tree.nodeDocument(of: template) == other)
  }
}
