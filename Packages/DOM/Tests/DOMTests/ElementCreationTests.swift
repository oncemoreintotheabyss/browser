import Infra
import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78.
// Each test names the file under dom/nodes/ it came from.
@Suite struct ElementCreationTests {
  static let validNames = [
    "foo", "f1oo", "foo1", "f\u{BC6}", "foo\u{BC6}", ":", ":foo", "f:oo", "foo:", "f:o:o", "f::oo",
    "f::oo:", "foo:0", "foo:_", "foo:\u{BC6}", "foo:foo\u{BC6}", "foo\u{BC6}:foo", "xml", "xmlns",
    "xmlfoo", "xml:foo", "xmlns:foo", "xmlfoo:bar", "svg", "math", "FOO", "mar\u{212A}",
    "\u{130}nput", "\u{131}nput", "\u{300}foo", "f}oo", "foo}", "\u{FFFF}foo", "f\u{FFFF}oo",
    "foo\u{FFFF}", "f<oo", "\u{300}",
  ]

  static func asciiLowercase(_ string: String) -> String {
    String(
      String.UnicodeScalarView(
        string.unicodeScalars.map {
          $0 >= "A" && $0 <= "Z" ? Unicode.Scalar($0.value + 32) ?? $0 : $0
        }
      )
    )
  }

  static func asciiUppercase(_ string: String) -> String {
    String(
      String.UnicodeScalarView(
        string.unicodeScalars.map {
          $0 >= "a" && $0 <= "z" ? Unicode.Scalar($0.value - 32) ?? $0 : $0
        }
      )
    )
  }

  // Document-createElement.html, "createElement(...) in HTML document"
  @Test(arguments: validNames)
  func createElementInHTMLDocument(name: String) throws {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    let element = try tree.createElement(name, in: document)
    #expect(tree.kind(of: element) == .element)
    #expect(tree.localName(of: element) == Self.asciiLowercase(name))
    #expect(tree.tagName(of: element) == Self.asciiUppercase(name))
    #expect(tree.nodeName(of: element) == Self.asciiUppercase(name))
    #expect(tree.prefix(of: element) == nil)
    #expect(tree.namespaceURI(of: element) == String.htmlNamespace)
    #expect(tree.nodeDocument(of: element) == document)
  }

  // Document-createElement.html, "createElement(...) in XML document"
  @Test(arguments: validNames)
  func createElementInXMLDocument(name: String) throws {
    var tree = DOMTree()
    let document = tree.createDocument(language: .xml)
    let element = try tree.createElement(name, in: document)
    #expect(tree.localName(of: element) == name)
    #expect(tree.tagName(of: element) == name)
    #expect(tree.prefix(of: element) == nil)
    #expect(tree.namespaceURI(of: element) == nil)
  }

  // Document-createElement.html, "createElement(...) in XHTML document"
  @Test(arguments: validNames)
  func createElementInXHTMLDocument(name: String) throws {
    var tree = DOMTree()
    let document = tree.createDocument(language: .xml, contentType: "application/xhtml+xml")
    let element = try tree.createElement(name, in: document)
    #expect(tree.localName(of: element) == name)
    #expect(tree.tagName(of: element) == name)
    #expect(tree.prefix(of: element) == nil)
    #expect(tree.namespaceURI(of: element) == String.htmlNamespace)
  }

  // Document-createElement.html, "createElement(...) in ... document" for invalid names
  @Test(arguments: ["", "1foo", "1:foo", "fo o", "}foo", "<foo", "foo>", "<foo>", "-foo", ".foo"])
  func createElementRejectsInvalidName(name: String) {
    for language in [DocumentLanguage.html, .xml] {
      var tree = DOMTree()
      let document = tree.createDocument(language: language)
      #expect(throws: DOMError.invalidCharacter) {
        try tree.createElement(name, in: document)
      }
    }
  }

  // Document-createElementNS.js, the rows whose arguments are strings or null.
  @Test(
    arguments: [
      QualifiedNameCase(nil, "foo", nil),
      QualifiedNameCase(nil, "1foo", DOMError.invalidCharacter),
      QualifiedNameCase(nil, "f1oo", nil),
      QualifiedNameCase(nil, "\u{BC6}foo", nil),
      QualifiedNameCase(nil, "\u{37E}foo", nil),
      QualifiedNameCase(nil, "}foo", .invalidCharacter),
      QualifiedNameCase(nil, "f}oo", nil),
      QualifiedNameCase(nil, "\u{FFFF}foo", nil),
      QualifiedNameCase(nil, "<foo", .invalidCharacter),
      QualifiedNameCase(nil, "foo>", .invalidCharacter),
      QualifiedNameCase(nil, "f<oo", nil),
      QualifiedNameCase(nil, "^^", .invalidCharacter),
      QualifiedNameCase(nil, "fo o", .invalidCharacter),
      QualifiedNameCase(nil, "-foo", .invalidCharacter),
      QualifiedNameCase(nil, ".foo", .invalidCharacter),
      QualifiedNameCase(nil, ":foo", .invalidCharacter),
      QualifiedNameCase(nil, "f:oo", .namespace),
      QualifiedNameCase(nil, "foo:", .invalidCharacter),
      QualifiedNameCase(nil, "f:o:o", .namespace),
      QualifiedNameCase(nil, ":", .invalidCharacter),
      QualifiedNameCase(nil, "xml", nil),
      QualifiedNameCase(nil, "xmlns", .namespace),
      QualifiedNameCase(nil, "xmlfoo", nil),
      QualifiedNameCase(nil, "xml:foo", .namespace),
      QualifiedNameCase(nil, "xmlns:foo", .namespace),
      QualifiedNameCase(nil, "xmlfoo:bar", .namespace),
      QualifiedNameCase(nil, "null:xml", .namespace),
      QualifiedNameCase("", ":foo", .invalidCharacter),
      QualifiedNameCase("", "f:oo", .namespace),
      QualifiedNameCase("", "foo:", .invalidCharacter),
      QualifiedNameCase("http://example.com/", "foo", nil),
      QualifiedNameCase("http://example.com/", "1foo", .invalidCharacter),
      QualifiedNameCase("http://example.com/", "<foo>", .invalidCharacter),
      QualifiedNameCase("http://example.com/", "fo<o", nil),
      QualifiedNameCase("http://example.com/", ":foo", .invalidCharacter),
      QualifiedNameCase("http://example.com/", "f:oo", nil),
      QualifiedNameCase("http://example.com/", "f:o:o", nil),
      QualifiedNameCase("http://example.com/", "foo:", .invalidCharacter),
      QualifiedNameCase("http://example.com/", "f::oo", nil),
      QualifiedNameCase("http://example.com/", "a:0", .invalidCharacter),
      QualifiedNameCase("http://example.com/", "0:a", nil),
      QualifiedNameCase("http://example.com/", "a:_", nil),
      QualifiedNameCase("http://example.com/", "a:\u{BC6}", nil),
      QualifiedNameCase("http://example.com/", "\u{300}:a", nil),
      QualifiedNameCase("http://example.com/", "xml:test", .namespace),
      QualifiedNameCase("http://example.com/", "xmlns:test", .namespace),
      QualifiedNameCase("http://example.com/", "test:xmlns", nil),
      QualifiedNameCase("http://example.com/", "xmlns", .namespace),
      QualifiedNameCase("http://example.com/", "_:_", nil),
      QualifiedNameCase("http://example.com/", "a.b:c", nil),
      QualifiedNameCase("http://example.com/", "XMLNS", nil),
      QualifiedNameCase("http://example.com/", "XML:foo", nil),
      QualifiedNameCase("http://example.com/", "XMLNS:foo", nil),
      QualifiedNameCase("http://example.com/", "prefix::local", nil),
      QualifiedNameCase("http://example.com/", "namespaceURI:{", .invalidCharacter),
      QualifiedNameCase("http://example.com/", "namespaceURI:~", .invalidCharacter),
      QualifiedNameCase("/", "xmlns", .namespace),
      QualifiedNameCase("/", "xml:foo", .namespace),
      QualifiedNameCase("http://www.w3.org/XML/1998/namespace", "foo", nil),
      QualifiedNameCase("http://www.w3.org/XML/1998/namespace", "f:oo", nil),
      QualifiedNameCase("http://www.w3.org/XML/1998/namespace", "xmlns", .namespace),
      QualifiedNameCase("http://www.w3.org/XML/1998/namespace", "xml:foo", nil),
      QualifiedNameCase("http://www.w3.org/XML/1998/namespace", "xmlns:foo", .namespace),
      QualifiedNameCase("http://www.w3.org/XML/1998/namespaces", "xml:foo", .namespace),
      QualifiedNameCase("http://www.w3.org/xml/1998/namespace", "xml:foo", .namespace),
      QualifiedNameCase("http://www.w3.org/2000/xmlns/", "foo", .namespace),
      QualifiedNameCase("http://www.w3.org/2000/xmlns/", "1foo", .invalidCharacter),
      QualifiedNameCase("http://www.w3.org/2000/xmlns/", "f:oo", .namespace),
      QualifiedNameCase("http://www.w3.org/2000/xmlns/", "xml", .namespace),
      QualifiedNameCase("http://www.w3.org/2000/xmlns/", "xmlns", nil),
      QualifiedNameCase("http://www.w3.org/2000/xmlns/", "xml:foo", .namespace),
      QualifiedNameCase("http://www.w3.org/2000/xmlns/", "xmlns:foo", nil),
      QualifiedNameCase("http://www.w3.org/2000/xmlns/", "foo:xmlns", .namespace),
      QualifiedNameCase("foo:", "xmlns", .namespace),
      QualifiedNameCase("foo:", "xmlfoo:bar", nil),
    ])
  func createElementNS(row: QualifiedNameCase) throws {
    let namespace = row.namespace
    let qualifiedName = row.qualifiedName
    for language in [DocumentLanguage.html, .xml] {
      var tree = DOMTree()
      let document = tree.createDocument(language: language)
      if let error = row.error {
        #expect(throws: error) {
          try tree.createElement(qualifiedName: qualifiedName, namespace: namespace, in: document)
        }
        continue
      }
      let element = try tree.createElement(
        qualifiedName: qualifiedName,
        namespace: namespace,
        in: document
      )
      let scalars = qualifiedName.unicodeScalars
      let colon = scalars.firstIndex(of: ":")
      let prefix = colon.map { String(scalars[..<$0]) }
      let localName = colon.map { String(scalars[scalars.index(after: $0)...]) } ?? qualifiedName
      #expect(tree.namespaceURI(of: element) == (namespace == "" ? nil : namespace))
      #expect(tree.prefix(of: element) == prefix)
      #expect(tree.localName(of: element) == localName)
      #expect(tree.tagName(of: element) == qualifiedName)
    }
  }

  // Element-tagName.html
  @Test func tagNameUppercasesHTMLElementsInHTMLDocuments() throws {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    for (qualifiedName, tagName) in [("I", "I"), ("i", "I"), ("x:b", "X:B")] {
      let element = try tree.createElement(
        qualifiedName: qualifiedName,
        namespace: String.htmlNamespace,
        in: document
      )
      #expect(tree.tagName(of: element) == tagName)
    }
  }

  // Element-tagName.html
  @Test func tagNameKeepsCaseOutsideTheHTMLNamespace() throws {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    for qualifiedName in ["svg", "SVG", "s:svg", "s:SVG", "textPath"] {
      let element = try tree.createElement(
        qualifiedName: qualifiedName,
        namespace: String.svgNamespace,
        in: document
      )
      #expect(tree.tagName(of: element) == qualifiedName)
    }
    let other = try tree.createElement(
      qualifiedName: "mixedCase",
      namespace: "http://example.com/",
      in: document
    )
    #expect(tree.tagName(of: other) == "mixedCase")
  }

  // Not from web-platform-tests: the parser's entry point takes names as given.
  @Test func createElementWithoutValidationKeepsTheNameAsGiven() {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    let element = tree.createElement(
      localName: "a=b", namespace: String.htmlNamespace, in: document)
    #expect(tree.localName(of: element) == "a=b")
    #expect(tree.tagName(of: element) == "A=B")
    let text = tree.createTextNode("", in: document)
    #expect(tree.localName(of: text) == nil)
    #expect(tree.tagName(of: text) == nil)
  }
}
