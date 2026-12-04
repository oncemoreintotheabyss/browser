import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78.
// Each test names the file under dom/nodes/ it came from.
@Suite struct NodeCreationTests {
  @Test func documentIsItsOwnNodeDocument() {
    var tree = DOMTree()
    let html = tree.createDocument(language: .html)
    let xml = tree.createDocument(language: .xml)
    #expect(html != xml)
    #expect(tree.kind(of: html) == .document)
    #expect(tree.nodeName(of: html) == "#document")
    #expect(tree.nodeDocument(of: html) == html)
    #expect(tree.isHTMLDocument(html))
    #expect(!tree.isHTMLDocument(xml))
    #expect(tree.contentType(of: html) == "text/html")
    #expect(tree.contentType(of: xml) == "application/xml")
  }

  // Document-createComment-createTextNode.js
  @Test(arguments: ["\u{B}", "a -- b", "a-", "-b", "null", "undefined"])
  func createTextNodeAndComment(data: String) {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    let text = tree.createTextNode(data, in: document)
    #expect(tree.kind(of: text) == .text)
    #expect(tree.data(of: text) == data)
    #expect(tree.nodeName(of: text) == "#text")
    #expect(tree.nodeDocument(of: text) == document)
    let comment = tree.createComment(data, in: document)
    #expect(tree.kind(of: comment) == .comment)
    #expect(tree.data(of: comment) == data)
    #expect(tree.nodeName(of: comment) == "#comment")
    #expect(tree.nodeDocument(of: comment) == document)
  }

  @Test func setDataReplacesCharacterData() {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    let text = tree.createTextNode("before", in: document)
    tree.setData("after", of: text)
    #expect(tree.data(of: text) == "after")
    #expect(tree.data(of: document) == nil)
    tree.setData("ignored", of: document)
    #expect(tree.data(of: document) == nil)
  }

  // Document-createCDATASection.html
  @Test func createCDATASectionIsNotSupportedInHTMLDocuments() {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    #expect(throws: DOMError.notSupported) {
      try tree.createCDATASection("foo", in: document)
    }
  }

  // Document-createCDATASection-xhtml.xhtml
  @Test func createCDATASectionInXMLDocuments() throws {
    var tree = DOMTree()
    let document = tree.createDocument(language: .xml)
    for data in ["\u{B}", "a -- b", "a-", "-b", "null", "undefined"] {
      let section = try tree.createCDATASection(data, in: document)
      #expect(tree.kind(of: section) == .cdataSection)
      #expect(tree.kind(of: section).isText)
      #expect(tree.data(of: section) == data)
      #expect(tree.nodeName(of: section) == "#cdata-section")
    }
    #expect(throws: DOMError.invalidCharacter) {
      try tree.createCDATASection(" ]]>  ", in: document)
    }
  }

  // Document-createProcessingInstruction.js
  @Test(arguments: [
    ("A", "?>"), ("", "x"), ("-A", "x"), (".A", "x"), ("0A", "x"), (" A", "x"), ("\tA", "x"),
    ("A B", "x"), ("A\tB", "x"), ("\u{AA}", "x"), ("A\u{AA}", "x"), ("\u{BA}", "x"),
    ("A\u{BA}", "x"), ("\u{B7}A", "x"), ("\u{D7}A", "x"), ("A\u{D7}", "x"), ("\u{F7}A", "x"),
    ("A\u{F7}", "x"), ("\u{37E}", "x"), ("\u{2000}", "x"), ("\u{FFFE}", "x"), ("\u{FFFF}", "x"),
    ("\u{F0000}", "x"), ("\u{10FFFF}", "x"), ("\\A", "x"), ("\u{C}", "x"), ("0", "x"),
  ])
  func createProcessingInstructionRejects(target: String, data: String) {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    #expect(throws: DOMError.invalidCharacter) {
      try tree.createProcessingInstruction(target: target, data: data, in: document)
    }
  }

  // Document-createProcessingInstruction.js
  @Test(arguments: [
    "xml:fail", ":", "_0", "A-B", "A.B", "A\u{B7}A", "A\u{300}", "A\u{203F}", "a0", "\u{2B3}A",
    "\u{591}A.B", "\u{93F}A", "\u{20E3}A", "A\u{2166}", "\u{F900}", "\u{FFFD}", "\u{10000}",
    "\u{1F600}", "\u{EFFFF}",
  ])
  func createProcessingInstruction(target: String) throws {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    let instruction = try tree.createProcessingInstruction(target: target, data: "x", in: document)
    #expect(tree.kind(of: instruction) == .processingInstruction)
    #expect(tree.target(of: instruction) == target)
    #expect(tree.data(of: instruction) == "x")
    #expect(tree.nodeName(of: instruction) == target)
    #expect(tree.nodeDocument(of: instruction) == document)
  }

  // Not from wpt: the parser's entry point takes what it is given.
  @Test(arguments: [("A", "?>"), ("", "x"), ("0", "x"), ("xml-stylesheet", "href='a.css'")])
  func createProcessingInstructionUnchecked(target: String, data: String) {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    let instruction = tree.createProcessingInstruction(
      uncheckedTarget: target,
      data: data,
      in: document
    )
    #expect(tree.kind(of: instruction) == .processingInstruction)
    #expect(tree.target(of: instruction) == target)
    #expect(tree.data(of: instruction) == data)
    #expect(tree.nodeDocument(of: instruction) == document)
  }

  // DOMImplementation-createDocumentType.html
  @Test(
    arguments: [
      ["", "", ""],
      ["1foo", "", ""],
      ["@foo", "", ""],
      ["foo@", "", ""],
      ["f@oo", "", ""],
      ["edi:{", "", ""],
      ["test:root", "1234", ""],
      ["test:root", "1234", "test"],
      ["test:root", "test", "test"],
      ["_:_", "", ""],
      ["a-b:c.j", "", ""],
      ["foo", "", ""],
      ["edi:/", "", ""],
      ["edi:<", "", ""],
      ["edi:\"", "", ""],
      ["{", "", ""],
    ])
  func createDocumentType(identifiers: [String]) throws {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    let name = identifiers[0]
    let publicID = identifiers[1]
    let systemID = identifiers[2]
    let doctype = try tree.createDocumentType(
      validating: name,
      publicID: publicID,
      systemID: systemID,
      in: document
    )
    #expect(tree.kind(of: doctype) == .documentType)
    #expect(tree.name(of: doctype) == name)
    #expect(tree.nodeName(of: doctype) == name)
    #expect(tree.publicID(of: doctype) == publicID)
    #expect(tree.systemID(of: doctype) == systemID)
    #expect(tree.nodeDocument(of: doctype) == document)
  }

  // DOMImplementation-createDocumentType.html
  @Test(arguments: ["edi:>", "edi:a "])
  func createDocumentTypeRejects(name: String) {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    #expect(throws: DOMError.invalidCharacter) {
      try tree.createDocumentType(validating: name, in: document)
    }
  }

  @Test func createDocumentFragment() {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    let fragment = tree.createDocumentFragment(in: document)
    #expect(tree.kind(of: fragment) == .documentFragment)
    #expect(tree.nodeName(of: fragment) == "#document-fragment")
    #expect(tree.nodeDocument(of: fragment) == document)
  }

  @Test func kindSpecificReadsAreNilForOtherKinds() {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    let text = tree.createTextNode("text", in: document)
    #expect(tree.name(of: text) == nil)
    #expect(tree.publicID(of: text) == nil)
    #expect(tree.systemID(of: text) == nil)
    #expect(tree.target(of: text) == nil)
    #expect(tree.contentType(of: text) == nil)
    #expect(!tree.isHTMLDocument(text))
  }
}
