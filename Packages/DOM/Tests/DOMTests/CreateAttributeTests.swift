import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/Document-createAttribute.html, with the names from
// dom/nodes/productions.js.
@Suite struct CreateAttributeTests {
  var tree = DOMTree()
  let htmlDocument: NodeID
  let xmlDocument: NodeID

  static let validNames = [
    "x", "X", ":", "a:0", "invalid^Name", "\\", "'", "\"", "0", "0:a", ":a", "x:y:x", "~",
    "title", "TITLE",
  ]

  init() {
    htmlDocument = tree.createDocument(language: .html)
    xmlDocument = tree.createDocument(language: .xml)
  }

  // "HTML document.createAttribute("") should throw", and the XML one.
  @Test func anEmptyNameIsRefused() {
    var tree = tree
    #expect(throws: DOMError.invalidCharacter) { try tree.createAttribute("", in: htmlDocument) }
    #expect(throws: DOMError.invalidCharacter) { try tree.createAttribute("", in: xmlDocument) }
  }

  // "HTML document.createAttribute(name)": the name is lowercased.
  @Test(arguments: validNames)
  mutating func anHTMLDocumentLowercasesTheName(name: String) throws {
    let attribute = try tree.createAttribute(name, in: htmlDocument)
    #expect(tree.attribute(of: attribute) == Attribute(localName: name.lowercased(), value: ""))
    #expect(tree.ownerElement(of: attribute) == nil)
    #expect(tree.nodeDocument(of: attribute) == htmlDocument)
  }

  // "XML document.createAttribute(name)": the name is kept as given.
  @Test(arguments: validNames)
  mutating func anXMLDocumentKeepsTheName(name: String) throws {
    let attribute = try tree.createAttribute(name, in: xmlDocument)
    #expect(tree.attribute(of: attribute) == Attribute(localName: name, value: ""))
    #expect(tree.ownerElement(of: attribute) == nil)
  }

  // Document.createAttributeNS() validates and splits the qualified name, as
  // setAttributeNS() does.
  @Test mutating func createAttributeNSSplitsThePrefix() throws {
    let attribute = try tree.createAttribute(
      qualifiedName: "p:name",
      namespace: "ns",
      in: htmlDocument
    )
    #expect(
      tree.attribute(of: attribute)
        == Attribute(localName: "name", value: "", namespace: "ns", prefix: "p"))
    var copy = tree
    #expect(throws: DOMError.namespace) {
      try copy.createAttribute(qualifiedName: "p:name", namespace: nil, in: htmlDocument)
    }
  }
}
