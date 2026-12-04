import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/attributes.html. Each test carries the upstream test's name.
//
// Reading an attribute as a node mutates the tree, and `#expect` cannot call
// a mutating method, so each read is on its own line first.
@Suite struct AttributeNodeTests {
  var tree = DOMTree()
  let document: NodeID

  init() {
    document = tree.createDocument(language: .html)
  }

  /// The name and value of every attribute of `element`, in order.
  func namesAndValues(of element: NodeID) -> [[String]] {
    tree.attributes(of: element).map { [$0.qualifiedName, $0.value] }
  }

  // "Attribute loses its owner when removed"
  @Test mutating func attributeLosesItsOwnerWhenRemoved() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute("foo", "bar", on: element)
    let found = tree.attributeNode(at: 0, of: element)
    let attribute = try #require(found)
    #expect(tree.ownerElement(of: attribute) == element)
    tree.removeAttribute("foo", from: element)
    #expect(tree.ownerElement(of: attribute) == nil)
    #expect(tree.attribute(of: attribute).value == "bar")
  }

  // "Basic functionality of getAttributeNode/getAttributeNodeNS"
  @Test mutating func getAttributeNodeReturnsTheSameNodeEachTime() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute("foo", "bar", on: element)
    let attribute = tree.attributeNode(at: 0, of: element)
    let byName = tree.attributeNode("foo", of: element)
    let byNamespace = tree.attributeNode(localName: "foo", namespace: "", of: element)
    #expect(attribute != nil)
    #expect(byName == attribute)
    #expect(byNamespace == attribute)
    try tree.setAttribute(qualifiedName: "foo2", namespace: "x", value: "bar2", on: element)
    let second = tree.attributeNode(at: 1, of: element)
    let secondByNamespace = tree.attributeNode(localName: "foo2", namespace: "x", of: element)
    #expect(second != nil)
    #expect(secondByNamespace == second)
  }

  // "Basic functionality of setAttributeNode"
  @Test mutating func setAttributeNodeMovesADetachedAttribute() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute("foo", "bar", on: element)
    let found = tree.attributeNode("foo", of: element)
    let attribute = try #require(found)
    tree.removeAttribute("foo", from: element)
    let second = try tree.createElement("div", in: document)
    try tree.setAttributeNode(attribute, on: second)
    let byName = tree.attributeNode("foo", of: second)
    let byIndex = tree.attributeNode(at: 0, of: second)
    #expect(byName == attribute)
    #expect(byIndex == attribute)
    #expect(tree.ownerElement(of: attribute) == second)
    #expect(tree.attribute(of: attribute).value == "bar")

    let third = try tree.createElement("div", in: document)
    tree.removeAttribute("foo", from: second)
    try tree.setAttribute("foo", "baz", on: third)
    try tree.setAttributeNode(attribute, on: third)
    #expect(tree.attribute("foo", of: third) == "bar")
  }

  // "setAttributeNode should distinguish attributes with same local name and
  // different namespaces"
  @Test mutating func setAttributeNodeDistinguishesNamespaces() throws {
    let element = try tree.createElement("div", in: document)
    let first = try tree.createAttribute(qualifiedName: "p1:name", namespace: "ns1", in: document)
    tree.setValue("value1", of: first)
    let second = try tree.createAttribute(qualifiedName: "p2:name", namespace: "ns2", in: document)
    tree.setValue("value2", of: second)
    try tree.setAttributeNode(first, on: element)
    try tree.setAttributeNode(second, on: element)
    let found = tree.attributeNode(localName: "name", namespace: "ns1", of: element)
    let other = tree.attributeNode(localName: "name", namespace: "ns2", of: element)
    #expect(tree.attribute(of: try #require(found)).value == "value1")
    #expect(tree.attribute(of: try #require(other)).value == "value2")
  }

  // "setAttributeNode doesn't have case-insensitivity even with an HTMLElement 2"
  @Test mutating func setAttributeNodeReturnsTheAttributeItReplaced() throws {
    let element = try tree.createElement("div", in: document)
    let first = try tree.createAttribute(qualifiedName: "FOOBAR", namespace: "ns1", in: document)
    let second = try tree.createAttribute(qualifiedName: "FOOBAR", namespace: "ns1", in: document)
    let none = try tree.setAttributeNode(first, on: element)
    #expect(none == nil)
    #expect(tree.ownerElement(of: first) == element)
    #expect(tree.ownerElement(of: second) == nil)
    let replaced = try tree.setAttributeNode(second, on: element)
    #expect(replaced == first)
    #expect(tree.ownerElement(of: first) == nil)
    #expect(tree.ownerElement(of: second) == element)
  }

  // "setAttributeNode doesn't have case-insensitivity even with an HTMLElement 3"
  @Test mutating func setAttributeNodeComparesLocalNamesExactly() throws {
    let element = try tree.createElement("div", in: document)
    let first = try tree.createAttribute(qualifiedName: "foobar", namespace: "ns1", in: document)
    let second = try tree.createAttribute(qualifiedName: "FOOBAR", namespace: "ns1", in: document)
    let firstReplaced = try tree.setAttributeNode(first, on: element)
    let secondReplaced = try tree.setAttributeNode(second, on: element)
    #expect(firstReplaced == nil)
    #expect(secondReplaced == nil)
    #expect(tree.ownerElement(of: first) == element)
    #expect(tree.ownerElement(of: second) == element)
  }

  // "Basic functionality of setAttributeNodeNS"
  @Test mutating func setAttributeNodeReplacesTheValueOfANamespacedAttribute() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute(qualifiedName: "foo", namespace: "x", value: "bar", on: element)
    let found = tree.attributeNode(localName: "foo", namespace: "x", of: element)
    let attribute = try #require(found)
    tree.removeAttribute("foo", from: element)
    let second = try tree.createElement("div", in: document)
    try tree.setAttribute(qualifiedName: "foo", namespace: "x", value: "baz", on: second)
    try tree.setAttributeNode(attribute, on: second)
    #expect(tree.attribute(localName: "foo", namespace: "x", of: second) == "bar")
  }

  // "If attr's element is neither null nor element, throw an InUseAttributeError."
  @Test mutating func setAttributeNodeRefusesAnAttributeOfAnotherElement() throws {
    let element = try tree.createElement("div", in: document)
    let other = try tree.createElement("div", in: document)
    let attribute = try tree.createAttribute("foo", in: document)
    let replaced = try tree.setAttributeNode(attribute, on: element)
    #expect(replaced == nil)
    #expect(tree.ownerElement(of: attribute) == element)
    #expect(throws: DOMError.inUseAttribute) {
      var copy = tree
      try copy.setAttributeNode(attribute, on: other)
    }
  }

  // "Replacing an attr by itself"
  @Test mutating func setAttributeNodeWithItsOwnAttributeChangesNothing() throws {
    let element = try tree.createElement("div", in: document)
    let attribute = try tree.createAttribute("foo", in: document)
    try tree.setAttributeNode(attribute, on: element)
    try tree.setAttribute("bar", "qux", on: element)
    let replaced = try tree.setAttributeNode(attribute, on: element)
    let first = tree.attributeNode(at: 0, of: element)
    #expect(replaced == attribute)
    #expect(first == attribute)
  }

  // "Basic functionality of removeAttributeNode"
  @Test mutating func removeAttributeNodeDetachesTheAttribute() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute("foo", "bar", on: element)
    let found = tree.attributeNode("foo", of: element)
    let attribute = try #require(found)
    try tree.removeAttributeNode(attribute, from: element)
    let second = try tree.createElement("div", in: document)
    try tree.setAttributeNode(attribute, on: second)
    let first = tree.attributeNode(at: 0, of: second)
    #expect(first == attribute)
    #expect(tree.attributeCount(of: element) == 0)
  }

  // "setAttributeNode on bound attribute should throw InUseAttributeError"
  @Test mutating func setAttributeNodeRefusesAnAttachedAttribute() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute("foo", "bar", on: element)
    let found = tree.attributeNode("foo", of: element)
    let attribute = try #require(found)
    let other = try tree.createElement("div", in: document)
    #expect(throws: DOMError.inUseAttribute) {
      var copy = tree
      try copy.setAttributeNode(attribute, on: other)
    }
  }

  // "setAttributeNode called with an Attr that has the same name as an
  // existing one should not change attribute order"
  @Test mutating func setAttributeNodeKeepsTheReplacedAttributesPlace() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute("a", "b", on: element)
    try tree.setAttribute("c", "d", on: element)
    let attribute = try tree.createAttribute("a", in: document)
    tree.setValue("e", of: attribute)
    try tree.setAttributeNode(attribute, on: element)
    #expect(namesAndValues(of: element) == [["a", "e"], ["c", "d"]])
  }

  // The standard's "remove an attribute": removing an attribute that belongs to
  // another element throws NotFoundError.
  @Test mutating func removeAttributeNodeRefusesAnAttributeOfAnotherElement() throws {
    let element = try tree.createElement("div", in: document)
    let other = try tree.createElement("div", in: document)
    try tree.setAttribute("foo", "bar", on: element)
    let found = tree.attributeNode("foo", of: element)
    let attribute = try #require(found)
    #expect(throws: DOMError.notFound) {
      var copy = tree
      try copy.removeAttributeNode(attribute, from: other)
    }
  }

  // Setting the value of an attached attribute changes its element's attribute,
  // and records the change.
  @Test mutating func settingTheValueOfAnAttachedAttributeChangesTheElement() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute("foo", "bar", on: element)
    let found = tree.attributeNode("foo", of: element)
    let attribute = try #require(found)
    tree.startRecordingChanges()
    tree.setValue("baz", of: attribute)
    #expect(tree.attribute("foo", of: element) == "baz")
    let changes = tree.takeChanges()
    #expect(changes == [.attributeSet(element, localName: "foo", namespace: nil, oldValue: "bar")])
  }

  // An attached attribute's node document is its element's, wherever the
  // element moves.
  @Test mutating func attachedAttributesFollowTheirElementsDocument() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute("foo", "bar", on: element)
    let found = tree.attributeNode("foo", of: element)
    let attribute = try #require(found)
    let other = tree.createDocument(language: .html)
    try tree.adopt(element, into: other)
    #expect(tree.nodeDocument(of: attribute) == other)
  }

  // Freeing an element leaves its attribute nodes detached, with their values.
  @Test mutating func reclaimingAnElementDetachesItsAttributes() throws {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute("foo", "bar", on: element)
    let found = tree.attributeNode("foo", of: element)
    let attribute = try #require(found)
    tree.reclaim(keeping: [document])
    #expect(tree.ownerElement(of: attribute) == nil)
    #expect(tree.attribute(of: attribute).value == "bar")
  }
}
