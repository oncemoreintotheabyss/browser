import Infra
import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/attributes.html. Each test carries the upstream test's name.
@Suite struct ElementAttributesTests {
  var tree = DOMTree()
  let document: NodeID

  init() {
    document = tree.createDocument(language: .html)
  }

  /// Local name, value, namespace, and prefix of every attribute, in order.
  func summary(of element: NodeID) -> [[String?]] {
    tree.attributes(of: element).map { [$0.localName, $0.value, $0.namespace, $0.prefix] }
  }

  // "setAttribute should lowercase its name argument (upper case attribute)"
  @Test mutating func setAttributeLowercasesItsName() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute("ALIGN", "left", on: element)
    #expect(tree.attribute(localName: "ALIGN", namespace: "", of: element) == nil)
    #expect(tree.attribute(localName: "align", namespace: "", of: element) == "left")
    #expect(tree.attribute("align", of: element) == "left")
    try tree.setAttribute("CHEEseCaKe", "tasty", on: element)
    #expect(tree.attribute(localName: "CHEEseCaKe", namespace: "", of: element) == nil)
    #expect(tree.attribute(localName: "cheesecake", namespace: "", of: element) == "tasty")
    #expect(tree.attribute("cheesecake", of: element) == "tasty")
    #expect(tree.attribute("CheeseCake", of: element) == "tasty")
  }

  // "setAttribute should not throw even when qualifiedName starts with 'xmlns'"
  @Test mutating func setAttributeAllowsNamesStartingWithXMLNS() throws {
    let element = try tree.createElement("foo", in: document)
    for name in ["xmlns", "xmlns:a", "xmlnsx", "xmlns0"] {
      try tree.setAttribute(name, "success", on: element)
      #expect(tree.hasAttribute(name, of: element))
    }
  }

  // "setAttribute should not change the order of previously set attributes."
  @Test mutating func setAttributeKeepsOrder() throws {
    let element = try tree.createElement("foo", in: document)
    try tree.setAttribute("a", "1", on: element)
    try tree.setAttribute("b", "2", on: element)
    try tree.setAttribute("a", "3", on: element)
    try tree.setAttribute("c", "4", on: element)
    #expect(
      summary(of: element) == [["a", "3", nil, nil], ["b", "2", nil, nil], ["c", "4", nil, nil]])
  }

  // "setAttribute should set the first attribute with the given name"
  @Test mutating func setAttributeSetsTheFirstAttributeWithTheName() throws {
    let element = try tree.createElement("baz", in: document)
    try tree.setAttribute(qualifiedName: "attr", namespace: "ab", value: "fail", on: element)
    try tree.setAttribute(qualifiedName: "attr", namespace: "kl", value: "pass", on: element)
    try tree.setAttribute("attr", "pass", on: element)
    #expect(summary(of: element) == [["attr", "pass", "ab", nil], ["attr", "pass", "kl", nil]])
  }

  // "setAttribute should set the attribute with the given qualified name"
  @Test mutating func setAttributeMatchesQualifiedNames() throws {
    let element = try tree.createElement("baz", in: document)
    try tree.setAttribute(qualifiedName: "foo:bar", namespace: "foo", value: "1", on: element)
    #expect(tree.attribute("foo:bar", of: element) == "1")
    #expect(tree.attributes(of: element).first?.qualifiedName == "foo:bar")
    try tree.setAttribute("foo:bar", "2", on: element)
    #expect(tree.attribute("foo:bar", of: element) == "2")
    #expect(summary(of: element) == [["bar", "2", "foo", "foo"]])
  }

  // "null and the empty string should result in a null namespace."
  @Test mutating func emptyNamespaceIsNoNamespace() throws {
    let element = try tree.createElement("foo", in: document)
    try tree.setAttribute(qualifiedName: "aa", namespace: nil, value: "bb", on: element)
    try tree.setAttribute(qualifiedName: "xx", namespace: "", value: "bb", on: element)
    #expect(summary(of: element) == [["aa", "bb", nil, nil], ["xx", "bb", nil, nil]])
  }

  // "A namespace is required to use a prefix." through "The XMLNS namespace
  // should require xmlns as prefix or qualified name"
  @Test(
    arguments: [
      QualifiedNameCase("", "aa:bb", .namespace),
      QualifiedNameCase(nil, "aa:bb", .namespace),
      QualifiedNameCase("a", "xml:bb", .namespace),
      QualifiedNameCase("a", "xmlns:bb", .namespace),
      QualifiedNameCase("a", "xmlns", .namespace),
      QualifiedNameCase(String.xmlnsNamespace, "a:xmlns", .namespace),
      QualifiedNameCase(String.xmlnsNamespace, "b:foo", .namespace),
    ])
  mutating func setAttributeNSRejectsMismatchedNamespace(row: QualifiedNameCase) throws {
    let element = try tree.createElement("foo", in: document)
    #expect(throws: try #require(row.error)) {
      try tree.setAttribute(
        qualifiedName: row.qualifiedName,
        namespace: row.namespace,
        value: "fail",
        on: element
      )
    }
    #expect(tree.attributes(of: element).isEmpty)
  }

  // "XML-namespaced attributes don't need an xml prefix" through "xmlns should
  // be allowed as qualified name in the XMLNS namespace"
  @Test(
    arguments: [
      QualifiedNameCase(String.xmlNamespace, "a:bb"),
      QualifiedNameCase("ns", "a:xmlns"),
      QualifiedNameCase(String.xmlnsNamespace, "xmlns:a"),
      QualifiedNameCase(String.xmlnsNamespace, "xmlns"),
    ])
  mutating func setAttributeNSAccepts(row: QualifiedNameCase) throws {
    let qualifiedName = row.qualifiedName
    let parts = qualifiedName.split(separator: ":").map { String($0) }
    let localName = parts.last
    let prefix = parts.count == 2 ? parts.first : nil
    let element = try tree.createElement("foo", in: document)
    try tree.setAttribute(
      qualifiedName: qualifiedName,
      namespace: row.namespace,
      value: "pass",
      on: element
    )
    #expect(summary(of: element) == [[localName, "pass", row.namespace, prefix]])
    #expect(tree.attributes(of: element).first?.qualifiedName == qualifiedName)
  }

  // "Setting the same attribute with another prefix should not change the prefix"
  @Test mutating func setAttributeNSKeepsTheFirstPrefix() throws {
    let element = try tree.createElement("foo", in: document)
    try tree.setAttribute(qualifiedName: "foo:bar", namespace: "a", value: "X", on: element)
    #expect(summary(of: element) == [["bar", "X", "a", "foo"]])
    try tree.setAttribute(qualifiedName: "quux:bar", namespace: "a", value: "Y", on: element)
    #expect(summary(of: element) == [["bar", "Y", "a", "foo"]])
    tree.removeAttribute(localName: "bar", namespace: "a", from: element)
    #expect(tree.attributes(of: element).isEmpty)
  }

  // "Unset attributes return null"
  @Test mutating func unsetAttributesAreNil() throws {
    let element = try tree.createElement("div", in: document)
    #expect(!tree.hasAttribute("bar", of: element))
    #expect(tree.attribute("bar", of: element) == nil)
    #expect(tree.attribute(localName: "bar", namespace: nil, of: element) == nil)
    #expect(tree.attribute(localName: "bar", namespace: "", of: element) == nil)
  }

  // "First set attribute is returned by getAttribute"
  @Test mutating func getAttributeReturnsTheFirstMatch() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute(qualifiedName: "attr", namespace: "ab", value: "t1", on: element)
    try tree.setAttribute(qualifiedName: "attr", namespace: "kl", value: "t2", on: element)
    #expect(tree.attribute("attr", of: element) == "t1")
    #expect(tree.attribute(localName: "attr", namespace: "ab", of: element) == "t1")
    #expect(tree.attribute(localName: "attr", namespace: "kl", of: element) == "t2")
    #expect(tree.attribute(localName: "attr", namespace: nil, of: element) == nil)
  }

  // Element-removeAttribute.html, "removeAttribute should remove the first
  // attribute, irrespective of namespace, when the first attribute is not in a
  // namespace" and "... when the first attribute is in a namespace"
  @Test mutating func removeAttributeRemovesTheFirstMatch() throws {
    let first = try tree.createElement("p", in: document)
    try tree.setAttribute("x", "first", on: first)
    try tree.setAttribute(qualifiedName: "foo:x", namespace: "foo", value: "second", on: first)
    #expect(tree.attributes(of: first).count == 2)
    #expect(tree.attribute("x", of: first) == "first")
    tree.removeAttribute("x", from: first)
    #expect(summary(of: first) == [["x", "second", "foo", "foo"]])

    let second = try tree.createElement("p", in: document)
    try tree.setAttribute(qualifiedName: "x", namespace: "foo", value: "first", on: second)
    try tree.setAttribute(qualifiedName: "x", namespace: "foo2", value: "second", on: second)
    tree.removeAttribute("x", from: second)
    #expect(summary(of: second) == [["x", "second", "foo2", nil]])
  }

  // Not from web-platform-tests: the parser's entry point takes names as given.
  @Test mutating func setAttributeWithoutValidationKeepsTheNameAsGiven() throws {
    let element = try tree.createElement("div", in: document)
    tree.setAttribute(Attribute(localName: "a=b", value: "1"), on: element)
    tree.setAttribute(
      Attribute(localName: "href", value: "#", namespace: String.xlinkNamespace, prefix: "xlink"),
      on: element
    )
    tree.setAttribute(Attribute(localName: "a=b", value: "2"), on: element)
    #expect(
      summary(of: element) == [
        ["a=b", "2", nil, nil], ["href", "#", String.xlinkNamespace, "xlink"],
      ])
    #expect(tree.attribute("xlink:href", of: element) == "#")
  }

  @Test mutating func attributeOperationsIgnoreNodesThatAreNotElements() throws {
    let text = tree.createTextNode("text", in: document)
    try tree.setAttribute("a", "1", on: text)
    tree.setAttribute(Attribute(localName: "a", value: "1"), on: text)
    #expect(tree.attributes(of: text).isEmpty)
    #expect(tree.attribute("a", of: text) == nil)
    #expect(!tree.hasAttribute("a", of: text))
    #expect(tree.removeAttribute("a", from: text) == nil)
    #expect(tree.removeAttribute(localName: "a", namespace: nil, from: text) == nil)
  }
}
