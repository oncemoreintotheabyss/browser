import Testing

@testable import DOM

/// Lookup by ID goes through an index the mutations keep up to date. These
/// check that every way of changing an ID, or where its element is, keeps the
/// answer what a walk of the tree would give.
@Suite struct IDIndexTests {
  var tree = DOMTree()
  let fixture: HTMLDocumentFixture
  var document: NodeID { fixture.document }

  init() throws {
    fixture = try HTMLDocumentFixture(in: &tree)
  }

  mutating func div(id: String) throws -> NodeID {
    let element = try tree.createElement("div", in: document)
    try tree.setAttribute("id", id, on: element)
    return element
  }

  /// What `element(withID:in:)` answered before the index: the first match of
  /// a walk in tree order.
  func walk(for id: String, in root: NodeID) -> NodeID? {
    tree.descendants(of: root).first { tree.id(of: $0) == id }
  }

  @Test mutating func treeOrderDecidesAfterAMove() throws {
    let first = try tree.append(div(id: "a"), to: fixture.body)
    let second = try tree.append(div(id: "a"), to: fixture.body)
    #expect(tree.element(withID: "a", in: document) == first)
    try tree.insert(second, into: fixture.body, before: first)
    #expect(tree.element(withID: "a", in: document) == second)
    #expect(walk(for: "a", in: document) == second)
  }

  @Test mutating func theParserEntryPointSetsAnID() throws {
    let element = try tree.createElement("div", in: document)
    tree.setAttribute(Attribute(localName: "id", value: "parsed"), on: element)
    try tree.append(element, to: fixture.body)
    #expect(tree.element(withID: "parsed", in: document) == element)
    tree.setAttribute(Attribute(localName: "id", value: "again"), on: element)
    #expect(tree.element(withID: "parsed", in: document) == nil)
    #expect(tree.element(withID: "again", in: document) == element)
  }

  @Test mutating func removingTheIDByNamespaceRemovesIt() throws {
    let element = try tree.append(div(id: "gone"), to: fixture.body)
    tree.removeAttribute(localName: "id", namespace: nil, from: element)
    #expect(tree.element(withID: "gone", in: document) == nil)
  }

  @Test mutating func anEmptyIDIsNoID() throws {
    let element = try tree.append(div(id: "x"), to: fixture.body)
    try tree.setAttribute("id", "", on: element)
    #expect(tree.element(withID: "x", in: document) == nil)
    try tree.setAttribute("id", "x", on: element)
    #expect(tree.element(withID: "x", in: document) == element)
  }

  @Test mutating func aCopyHasTheIDToo() throws {
    let element = try div(id: "copied")
    let copy = tree.clone(element)
    let parent = try tree.createElement("section", in: document)
    try tree.append(copy, to: parent)
    #expect(tree.element(withID: "copied", in: parent) == copy)
    try tree.append(element, to: fixture.body)
    #expect(tree.element(withID: "copied", in: document) == element)
  }

  @Test mutating func onlyDescendantsOfTheRootCount() throws {
    let section = try tree.append(div(id: "same"), to: fixture.body)
    let inside = try tree.append(div(id: "same"), to: section)
    let other = tree.createDocument(language: .html)
    let elsewhere = try tree.createElement("div", in: other)
    try tree.setAttribute("id", "same", on: elsewhere)
    try tree.append(elsewhere, to: other)
    #expect(tree.element(withID: "same", in: section) == inside)
    #expect(tree.element(withID: "same", in: document) == section)
    #expect(tree.element(withID: "same", in: other) == elsewhere)
    #expect(tree.element(withID: "same", in: inside) == nil)
  }

  @Test mutating func templateContentsAreTheirOwnTree() throws {
    let template = try tree.append(tree.createElement("template", in: document), to: fixture.body)
    let contents = try #require(tree.templateContents(of: template))
    let element = try tree.append(div(id: "inert"), to: contents)
    #expect(tree.element(withID: "inert", in: document) == nil)
    #expect(tree.element(withID: "inert", in: contents) == element)
  }
}
