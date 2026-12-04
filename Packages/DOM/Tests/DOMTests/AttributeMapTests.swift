import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/attributes-namednodemap.html. Each test carries the upstream
// test's name. The tests of named properties on the map belong to the
// bindings.
//
// Reading an attribute as a node mutates the tree, and `#expect` cannot call
// a mutating method, so each read is on its own line first.
@Suite struct AttributeMapTests {
  var tree = DOMTree()
  let document: NodeID

  init() {
    document = tree.createDocument(language: .html)
  }

  // "an attribute set by setAttribute should be accessible as a field on the
  // `attributes` field of an Element"
  @Test mutating func anAttributeSetBySetAttributeIsInTheMap() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute("x", "first", on: element)
    #expect(tree.attributeCount(of: element) == 1)
    let found = tree.attributeNode("x", of: element)
    #expect(tree.attribute(of: try #require(found)).value == "first")
  }

  // "setNamedItem and removeNamedItem on `attributes` should add and remove
  // fields from `attributes`"
  @Test mutating func setNamedItemAndRemoveNamedItem() throws {
    let element = try tree.createElement("div", in: document)
    #expect(tree.attributeCount(of: element) == 0)
    let first = try tree.createAttribute("attr1", in: document)
    try tree.setAttributeNode(first, on: element)
    let firstFound = tree.attributeNode("attr1", of: element)
    #expect(firstFound == first)
    #expect(tree.attributeCount(of: element) == 1)
    let second = try tree.createAttribute("attr2", in: document)
    try tree.setAttributeNode(second, on: element)
    let secondFound = tree.attributeNode("attr2", of: element)
    #expect(secondFound == second)
    #expect(tree.attributeCount(of: element) == 2)
    let firstRemoved = try tree.removeAttributeNode(named: "attr1", from: element)
    #expect(firstRemoved == first)
    #expect(tree.attributeCount(of: element) == 1)
    let secondRemoved = try tree.removeAttributeNode(named: "attr2", from: element)
    #expect(secondRemoved == second)
    #expect(tree.attributeCount(of: element) == 0)
  }

  // "an attribute with a set namespace should be accessible as a field on the
  // `attributes` field of an Element": getNamedItem matches the qualified name.
  @Test mutating func getNamedItemMatchesAnAttributeInANamespace() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute(qualifiedName: "x", namespace: "foo", value: "first", on: element)
    #expect(tree.attributeCount(of: element) == 1)
    let found = tree.attributeNode("x", of: element)
    #expect(tree.attribute(of: try #require(found)).value == "first")
  }

  // The standard's removeNamedItem() and removeNamedItemNS() throw
  // NotFoundError when there is no such attribute.
  @Test mutating func removingAMissingItemThrows() throws {
    let element = try tree.createElement("div", in: document)
    #expect(throws: DOMError.notFound) {
      var copy = tree
      try copy.removeAttributeNode(named: "x", from: element)
    }
    #expect(throws: DOMError.notFound) {
      var copy = tree
      try copy.removeAttributeNode(localName: "x", namespace: nil, from: element)
    }
  }

  // item() past the end is null.
  @Test mutating func itemPastTheEndIsNil() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute("x", "first", on: element)
    let found = tree.attributeNode(at: 1, of: element)
    #expect(found == nil)
  }
}
