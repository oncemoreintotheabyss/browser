import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/attributes.html (toggleAttribute and getAttributeNames) and
// dom/nodes/Element-hasAttributes.html. Each test carries the upstream test's
// name.
@Suite struct AttributeQueryTests {
  var tree = DOMTree()
  let document: NodeID

  init() {
    document = tree.createDocument(language: .html)
  }

  /// Local name, value, namespace, and prefix of every attribute, in order.
  func summary(of element: NodeID) -> [[String?]] {
    tree.attributes(of: element).map { [$0.localName, $0.value, $0.namespace, $0.prefix] }
  }

  // "When qualifiedName does not match the Name production, an
  // INVALID_CHARACTER_ERR exception is to be thrown. (toggleAttribute)"
  @Test mutating func toggleAttributeRefusesAnInvalidName() throws {
    let element = try tree.createElement("foo", in: document)
    var copy = tree
    #expect(throws: DOMError.invalidCharacter) { try copy.toggleAttribute("", on: element) }
  }

  // "toggleAttribute should lowercase its name argument (upper case attribute)"
  @Test mutating func toggleAttributeLowercasesItsName() throws {
    let element = try tree.createElement("div", in: document)
    let added = try tree.toggleAttribute("ALIGN", on: element)
    #expect(added)
    #expect(tree.attribute(localName: "ALIGN", namespace: "", of: element) == nil)
    #expect(tree.attribute(localName: "align", namespace: "", of: element) == "")
    let kept = try tree.toggleAttribute("ALIGN", on: element)
    #expect(!kept)
    #expect(!tree.hasAttribute("align", of: element))
  }

  // "toggleAttribute should not throw even when qualifiedName starts with
  // 'xmlns'"
  @Test mutating func toggleAttributeAllowsNamesStartingWithXMLNS() throws {
    let element = try tree.createElement("foo", in: document)
    for name in ["xmlns", "xmlns:a", "xmlnsx", "xmlns0"] {
      let added = try tree.toggleAttribute(name, on: element)
      #expect(added)
      #expect(tree.hasAttribute(name, of: element))
    }
  }

  // "Basic functionality should be intact. (toggleAttribute)"
  @Test mutating func toggleAttributeWithAndWithoutForce() throws {
    let element = try tree.createElement("foo", in: document)
    for name in CreateAttributeTests.validNames {
      let results = [
        try tree.toggleAttribute(name, on: element),
        try tree.toggleAttribute(name, on: element),
        try tree.toggleAttribute(name, force: true, on: element),
        try tree.toggleAttribute(name, force: true, on: element),
      ]
      #expect(results == [true, false, true, true])
      #expect(tree.hasAttribute(name, of: element))
      let removed = try tree.toggleAttribute(name, force: false, on: element)
      #expect(!removed)
      #expect(!tree.hasAttribute(name, of: element))
    }
  }

  // "toggleAttribute should not change the order of previously set
  // attributes."
  @Test mutating func toggleAttributeKeepsOrder() throws {
    let element = try tree.createElement("foo", in: document)
    try tree.toggleAttribute("a", on: element)
    try tree.toggleAttribute("b", on: element)
    try tree.setAttribute("a", "thing", on: element)
    try tree.toggleAttribute("c", on: element)
    #expect(
      summary(of: element) == [
        ["a", "thing", nil, nil], ["b", "", nil, nil], ["c", "", nil, nil],
      ])
  }

  // "toggleAttribute should set the first attribute with the given name"
  @Test mutating func toggleAttributeRemovesTheFirstAttributeWithTheName() throws {
    let element = try tree.createElement("baz", in: document)
    try tree.setAttribute(qualifiedName: "attr", namespace: "ab", value: "fail", on: element)
    try tree.setAttribute(qualifiedName: "attr", namespace: "kl", value: "pass", on: element)
    try tree.toggleAttribute("attr", on: element)
    #expect(summary(of: element) == [["attr", "pass", "kl", nil]])
  }

  // "toggleAttribute should set the attribute with the given qualified name"
  @Test mutating func toggleAttributeMatchesTheQualifiedName() throws {
    let element = try tree.createElement("baz", in: document)
    try tree.setAttribute(qualifiedName: "foo:bar", namespace: "foo", value: "1", on: element)
    try tree.setAttribute(qualifiedName: "foo:bat", namespace: "foo", value: "2", on: element)
    try tree.toggleAttribute("foo:bar", on: element)
    #expect(!tree.hasAttribute("foo:bar", of: element))
    #expect(summary(of: element) == [["bat", "2", "foo", "foo"]])
  }

  // "getAttributeNames tests"
  @Test mutating func attributeNames() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute("foo", "bar", on: element)
    #expect(tree.attributeNames(of: element) == ["foo"])
    tree.removeAttribute("foo", from: element)
    #expect(tree.attributeNames(of: element) == [])
    try tree.setAttribute("foo", "bar", on: element)
    try tree.setAttribute(qualifiedName: "FOO", namespace: "", value: "bar", on: element)
    try tree.setAttribute(qualifiedName: "foo", namespace: "dummy1", value: "bar", on: element)
    try tree.setAttribute(
      qualifiedName: "dummy:foo", namespace: "dummy2", value: "bar", on: element)
    #expect(tree.attributeNames(of: element) == ["foo", "FOO", "foo", "dummy:foo"])
    tree.removeAttribute(localName: "FOO", namespace: "", from: element)
    #expect(tree.attributeNames(of: element) == ["foo", "foo", "dummy:foo"])
  }

  // "element.hasAttributes() must return false when the element does not have
  // attribute.", "… must return true when the element has attribute."
  @Test mutating func hasAttributes() throws {
    let element = try tree.createElement("div", in: document)
    #expect(!tree.hasAttributes(element))
    try tree.setAttribute("class", "foo", on: element)
    #expect(tree.hasAttributes(element))
    #expect(!tree.hasAttributes(document))
  }
}
