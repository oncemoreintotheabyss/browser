import Infra
import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78.
// Each test names the file under dom/nodes/ it came from and carries the
// upstream test's name.
@Suite struct ElementLookupTests {
  var tree = DOMTree()
  let fixture: HTMLDocumentFixture
  var document: NodeID { fixture.document }

  init() throws {
    fixture = try HTMLDocumentFixture(in: &tree)
  }

  mutating func appendDiv(
    id: String,
    name: String? = nil,
    to parent: NodeID? = nil
  ) throws -> NodeID {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute("id", id, on: element)
    if let name { try tree.setAttribute("data-name", name, on: element) }
    return try tree.append(element, to: parent ?? fixture.body)
  }

  // Document-getElementById.html, "Calling document.getElementById with an
  // empty string argument."
  @Test mutating func emptyIDFindsNothing() throws {
    let element = try tree.append(tree.createElement("div", in: document), to: fixture.body)
    try tree.setAttribute("id", "", on: element)
    #expect(tree.element(withID: "", in: document) == nil)
    #expect(tree.id(of: element) == nil)
  }

  // Document-getElementById.html, "Document.getElementById with a
  // script-inserted element"
  @Test mutating func insertedAndRemovedElement() throws {
    let element = try appendDiv(id: "test2")
    #expect(tree.element(withID: "test2", in: document) == element)
    #expect(tree.id(of: element) == "test2")
    try tree.removeChild(element, from: fixture.body)
    #expect(tree.element(withID: "test2", in: document) == nil)
  }

  // Document-getElementById.html, "update `id` attribute via
  // setAttribute/removeAttribute"
  @Test mutating func changingTheIDAttribute() throws {
    let element = try appendDiv(id: "test3")
    try tree.setAttribute("id", "test3-updated", on: element)
    #expect(tree.element(withID: "test3-updated", in: document) == element)
    #expect(tree.element(withID: "test3", in: document) == nil)
    tree.removeAttribute("id", from: element)
    #expect(tree.element(withID: "test3-updated", in: document) == nil)
    #expect(tree.id(of: element) == nil)
  }

  // Document-getElementById.html, "Ensure that the id attribute only affects
  // elements present in a document" and "Modern browsers optimize this method
  // with using internal id cache. This test checks that their optimization
  // should effect only append to `Document`, not append to `Node`."
  @Test mutating func onlyElementsInTheDocumentAreFound() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute("id", "test4-should-not-exist", on: element)
    #expect(tree.element(withID: "test4-should-not-exist", in: document) == nil)
    let detachedParent = try tree.createElement("div", in: document)
    try tree.append(element, to: detachedParent)
    #expect(tree.element(withID: "test4-should-not-exist", in: document) == nil)
    #expect(tree.element(withID: "test4-should-not-exist", in: detachedParent) == element)
    try tree.append(element, to: fixture.body)
    #expect(tree.element(withID: "test4-should-not-exist", in: document) == element)
  }

  // Document-getElementById.html, "in tree order, within the context object's
  // tree"
  @Test mutating func firstInTreeOrderWins() throws {
    let first = try appendDiv(id: "test5", name: "1st")
    let nested = try appendDiv(id: "test5", name: "2nd", to: first)
    let last = try appendDiv(id: "test5", name: "4th")
    #expect(tree.element(withID: "test5", in: document) == first)
    #expect(tree.element(withID: "test5", in: first) == nested)
    tree.remove(first)
    #expect(tree.element(withID: "test5", in: document) == last)
  }

  // Not from web-platform-tests: only an `id` attribute in no namespace gives
  // an element its ID. https://dom.spec.whatwg.org/#concept-id
  @Test mutating func namespacedIDAttributeIsNotAnID() throws {
    let element = try tree.append(tree.createElement("div", in: document), to: fixture.body)
    try tree.setAttribute(
      qualifiedName: "x:id", namespace: "urn:x", value: "namespaced", on: element)
    #expect(tree.id(of: element) == nil)
    #expect(tree.element(withID: "namespaced", in: document) == nil)
  }

  // Document-Element-getElementsByTagName.js, "HTML element with uppercase
  // tagName never matches in HTML Documents"
  @Test mutating func uppercaseHTMLElementNeverMatches() throws {
    let element = try tree.createElement(
      qualifiedName: "I", namespace: String.htmlNamespace, in: document)
    try tree.append(element, to: fixture.body)
    #expect(tree.localName(of: element) == "I")
    #expect(tree.elements(withTagName: "I", in: document).isEmpty)
    #expect(tree.elements(withTagName: "i", in: document).isEmpty)
  }

  // Document-Element-getElementsByTagName.js, "Element in non-HTML namespace,
  // no prefix, lowercase name" through "Element in non-HTML namespace, prefix,
  // uppercase name"
  @Test(arguments: ["st", "ST", "te:st", "te:ST"])
  mutating func elementOutsideTheHTMLNamespace(qualifiedName: String) throws {
    let element = try tree.createElement(
      qualifiedName: qualifiedName, namespace: "test", in: document)
    try tree.append(element, to: fixture.body)
    for candidate in ["st", "ST", "te:st", "te:ST"] {
      let expected = candidate == qualifiedName ? [element] : []
      #expect(tree.elements(withTagName: candidate, in: document) == expected)
      #expect(tree.elements(withTagName: candidate, in: fixture.body) == expected)
    }
  }

  // Document-Element-getElementsByTagName.js, "Element in HTML namespace, no
  // prefix, non-ascii characters in name" through "Element in non-HTML
  // namespace, prefix, non-ascii characters in name"
  @Test mutating func nonASCIINames() throws {
    let html = try tree.append(tree.createElement("aÇ", in: document), to: fixture.body)
    #expect(tree.localName(of: html) == "aÇ")
    #expect(tree.elements(withTagName: "AÇ", in: document) == [html])
    #expect(tree.elements(withTagName: "aÇ", in: document) == [html])
    #expect(tree.elements(withTagName: "aç", in: document).isEmpty)
    tree.remove(html)

    let other = try tree.createElement(qualifiedName: "AÇ", namespace: "test", in: document)
    try tree.append(other, to: fixture.body)
    #expect(tree.elements(withTagName: "AÇ", in: document) == [other])
    #expect(tree.elements(withTagName: "aÇ", in: document).isEmpty)
    tree.remove(other)

    let prefixed = try tree.createElement(
      qualifiedName: "test:aÇ",
      namespace: String.htmlNamespace,
      in: document
    )
    try tree.append(prefixed, to: fixture.body)
    #expect(tree.elements(withTagName: "TEST:AÇ", in: document) == [prefixed])
    #expect(tree.elements(withTagName: "test:aÇ", in: document) == [prefixed])
    #expect(tree.elements(withTagName: "test:aç", in: document).isEmpty)
  }

  // Document-Element-getElementsByTagName.js, "getElementsByTagName('*')" and
  // "getElementsByTagName() should be a live collection" (each call here is a
  // fresh list, so it reflects the tree as it is)
  @Test mutating func everyElementAndChanges() throws {
    try tree.append(tree.createComment("not an element", in: document), to: fixture.body)
    let first = try tree.append(tree.createElement("abc", in: document), to: fixture.body)
    #expect(
      tree.elements(withTagName: "*", in: document).map { tree.nodeName(of: $0) } == [
        "HTML", "HEAD", "TITLE", "BODY", "ABC",
      ]
    )
    #expect(tree.elements(withTagName: "*", in: fixture.body) == [first])
    #expect(tree.elements(withTagName: "abc", in: document) == [first])
    let second = try tree.append(tree.createElement("abc", in: document), to: fixture.body)
    #expect(tree.elements(withTagName: "ABC", in: document) == [first, second])
    tree.remove(second)
    #expect(tree.elements(withTagName: "abc", in: document) == [first])
  }

  // Document-getElementsByTagName-xhtml.xhtml, "HTML element with uppercase
  // tag name matches in XHTML documents"
  @Test mutating func xmlDocumentsMatchExactly() throws {
    let xml = tree.createDocument(language: .xml)
    let root = try tree.append(
      tree.createElement(qualifiedName: "Root", namespace: String.htmlNamespace, in: xml),
      to: xml
    )
    #expect(tree.elements(withTagName: "Root", in: xml) == [root])
    #expect(tree.elements(withTagName: "root", in: xml).isEmpty)
  }

  // Document-Element-getElementsByTagNameNS.js, "getElementsByTagNameNS('*',
  // 'body')", "Empty string namespace", "body element in test namespace,
  // prefix", "BODY element in test namespace, no prefix", and
  // "getElementsByTagNameNS('*', '*')"
  @Test mutating func byNamespaceAndLocalName() throws {
    let plain = try tree.createElement(qualifiedName: "body", namespace: nil, in: document)
    let other = try tree.createElement(qualifiedName: "te:body", namespace: "test", in: document)
    try tree.append(plain, to: fixture.body)
    try tree.append(other, to: fixture.body)
    #expect(tree.elements(withLocalName: "*", namespace: "*", in: document).count == 6)
    #expect(
      tree.elements(withLocalName: "body", namespace: "*", in: document)
        == [fixture.body, plain, other]
    )
    #expect(
      tree.elements(withLocalName: "body", namespace: String.htmlNamespace, in: document)
        == [fixture.body]
    )
    #expect(tree.elements(withLocalName: "body", namespace: "", in: document) == [plain])
    #expect(tree.elements(withLocalName: "body", namespace: nil, in: document) == [plain])
    #expect(tree.elements(withLocalName: "*", namespace: "test", in: document) == [other])
    #expect(
      tree.elements(withLocalName: "BODY", namespace: String.htmlNamespace, in: document).isEmpty)
    #expect(tree.elements(withLocalName: "te:body", namespace: "test", in: document).isEmpty)
  }

  mutating func setClass(_ value: String, on element: NodeID) throws {
    try tree.setAttribute("class", value, on: element)
  }

  // getElementsByClassName-01.htm, getElementsByClassName-02.htm, and
  // getElementsByClassName-08.htm
  @Test mutating func classNamesAreSplitOnWhitespace() throws {
    try setClass("a\nb", on: fixture.documentElement)
    try setClass("a\n", on: fixture.body)
    #expect(tree.classNames(of: fixture.documentElement) == ["a", "b"])
    #expect(tree.classNames(of: fixture.body) == ["a"])
    let both = [fixture.documentElement, fixture.body]
    #expect(tree.elements(withClassNames: "\ta\n", in: document) == both)
    #expect(tree.elements(withClassNames: "a\n", in: document) == both)
    #expect(tree.elements(withClassNames: "a\u{C}a", in: document) == both)
    #expect(tree.elements(withClassNames: "b", in: document) == [fixture.documentElement])
  }

  // Not from web-platform-tests: `hasClass` must agree with `classNames`.
  // https://dom.spec.whatwg.org/#concept-class
  @Test mutating func hasClassAgreesWithClassNames() throws {
    let element = try tree.append(tree.createElement("div", in: document), to: fixture.body)
    let values = [
      "", " ", "a", " a ", "a b", "ab", "a\tb\nc\u{C}d\re", "A", "é É", "aa a", "b a b",
    ]
    let candidates = ["", "a", "b", "c", "d", "e", "ab", "aa", "A", "é", "É", "a b", " "]
    for value in values {
      try setClass(value, on: element)
      let classes = tree.classNames(of: element)
      for candidate in candidates {
        #expect(
          tree.hasClass(candidate, of: element) == classes.contains(candidate),
          "\(candidate.debugDescription) in \(value.debugDescription)"
        )
      }
    }
    try setClass("Foo bar", on: element)
    #expect(!tree.hasClass("foo", of: element))
    #expect(tree.hasClass("foo", of: element, ignoringASCIICase: true))
    #expect(tree.hasClass("BAR", of: element, ignoringASCIICase: true))
    #expect(!tree.hasClass("fo", of: element, ignoringASCIICase: true))
    try setClass("\u{212A}", on: element)
    #expect(!tree.hasClass("k", of: element, ignoringASCIICase: true))
    tree.removeAttribute("class", from: element)
    #expect(!tree.hasClass("a", of: element))
    #expect(!tree.hasClass("a", of: document))
  }

  // getElementsByClassName-03.htm through getElementsByClassName-06.htm
  @Test mutating func changesToTheClassAttributeShow() throws {
    try setClass("a", on: fixture.documentElement)
    try setClass("a", on: fixture.body)
    try setClass("b", on: fixture.body)
    #expect(tree.elements(withClassNames: "a", in: document) == [fixture.documentElement])
    try setClass("a\tb", on: fixture.body)
    #expect(
      tree.elements(withClassNames: "a", in: document) == [fixture.documentElement, fixture.body]
    )
    tree.removeAttribute("class", from: fixture.body)
    #expect(tree.elements(withClassNames: "a", in: document) == [fixture.documentElement])
    let element = try tree.append(tree.createElement("foo", in: document), to: fixture.body)
    try setClass("a", on: element)
    #expect(
      tree.elements(withClassNames: "a", in: document) == [fixture.documentElement, element]
    )
  }

  // getElementsByClassName-13.htm: the root itself is never listed.
  @Test mutating func rootIsNotListed() throws {
    try setClass("a", on: fixture.body)
    let element = try tree.append(tree.createElement("x-y-z", in: document), to: fixture.body)
    try setClass("a", on: element)
    #expect(tree.elements(withClassNames: "a", in: fixture.body) == [element])
  }

  // getElementsByClassName-17.htm, and
  // https://dom.spec.whatwg.org/#concept-getelementsbyclassname step 2.
  @Test mutating func everyClassMustBePresent() throws {
    try setClass("a b", on: fixture.body)
    try setClass("b", on: fixture.head)
    #expect(tree.elements(withClassNames: "b a", in: document) == [fixture.body])
    #expect(tree.elements(withClassNames: "a c", in: document).isEmpty)
    #expect(tree.elements(withClassNames: "", in: document).isEmpty)
    #expect(tree.elements(withClassNames: " \n", in: document).isEmpty)
    #expect(tree.elements(withClassNames: "A", in: document).isEmpty)
  }

  // getElementsByClassName-14.htm, "document.getElementsByClassName():
  // case-insensitive (quirks mode)" and "Unicode-case should be sensitive even
  // in quirks mode."
  @Test mutating func quirksModeIgnoresASCIICase() throws {
    tree.setMode(.quirks, of: document)
    #expect(tree.mode(of: document) == .quirks)
    try setClass("a A", on: fixture.documentElement)
    try setClass("a a", on: fixture.body)
    #expect(tree.classNames(of: fixture.body) == ["a"])
    let lower = try tree.append(tree.createElement("div", in: document), to: fixture.body)
    try setClass("k", on: lower)
    let upper = try tree.append(tree.createElement("div", in: document), to: fixture.body)
    try setClass("K", on: upper)
    let kelvin = try tree.append(tree.createElement("div", in: document), to: fixture.body)
    try setClass("\u{212A}", on: kelvin)
    #expect(
      tree.elements(withClassNames: "A a", in: document) == [fixture.documentElement, fixture.body]
    )
    #expect(tree.elements(withClassNames: "\u{212A}", in: document) == [kelvin])
    #expect(tree.elements(withClassNames: "k", in: document) == [lower, upper])
  }
}
