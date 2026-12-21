import Infra
import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/ParentNode-append.html, ParentNode-prepend.html,
// ParentNode-replaceChildren.html, ChildNode-before.html, ChildNode-after.html,
// and ChildNode-replaceWith.html. Each ChildNode test upstream runs for a
// comment, an element, and a text node as the child, and so does each one
// here. `null` and `undefined` arguments are strings by the time they reach
// the tree. Upstream's elements x, y, z, and v are `elementX` and so on.
@Suite struct NodeListMutationTests {
  enum Kind: CaseIterable, Sendable {
    case comment
    case element
    case text
  }

  var tree = DOMTree()
  let document: NodeID

  init() {
    document = tree.createDocument(language: .html)
  }

  /// A child of `kind`, and how it is written out.
  mutating func child(_ kind: Kind) -> (node: NodeID, markup: String) {
    switch kind {
    case .comment: (tree.createComment("test", in: document), "<!--test-->")
    case .element: (element("test"), "<test></test>")
    case .text: (tree.createTextNode("test", in: document), "test")
    }
  }

  mutating func element(_ name: String) -> NodeID {
    tree.createElement(localName: name, namespace: String.htmlNamespace, in: document)
  }

  // ParentNode-append.html: "append() without any argument", "with one
  // element and text as argument, on a parent having a child", "with the same
  // element twice"
  @Test mutating func append() throws {
    let parent = element("div")
    try tree.append([], to: parent)
    #expect(tree.childrenMarkup(of: parent).isEmpty)
    try tree.append(element("test"), to: parent)
    let elementX = element("x")
    try tree.append([.node(elementX), .string("text")], to: parent)
    #expect(tree.childrenMarkup(of: parent) == "<test></test><x></x>text")
    let elementY = element("y")
    try tree.append([.node(elementX), .node(elementY), .node(elementX)], to: parent)
    #expect(tree.childrenMarkup(of: parent) == "<test></test>text<y></y><x></x>")
  }

  // ParentNode-prepend.html: "prepend() with one element and text as
  // argument, on a parent having a child", "prepend() without any argument"
  @Test mutating func prepend() throws {
    let parent = element("div")
    try tree.append(element("test"), to: parent)
    let elementX = element("x")
    try tree.prepend([.node(elementX), .string("text")], to: parent)
    #expect(tree.childrenMarkup(of: parent) == "<x></x>text<test></test>")
    try tree.prepend([], to: parent)
    #expect(tree.childrenMarkup(of: parent) == "<x></x>text<test></test>")
  }

  // ParentNode-replaceChildren.html: "replaceChildren() with one element and
  // text as argument, on a parent having a child", "… without any argument …"
  @Test mutating func replaceChildren() throws {
    let parent = element("div")
    try tree.append(element("test"), to: parent)
    let elementX = element("x")
    try tree.replaceChildren(of: parent, with: [.node(elementX), .string("text")])
    #expect(tree.childrenMarkup(of: parent) == "<x></x>text")
    try tree.replaceChildren(of: parent, with: [])
    #expect(tree.childrenMarkup(of: parent).isEmpty)
  }

  // Converting a list appends each item to a fragment, which a document
  // cannot go into.
  @Test mutating func aListThatCannotGoIntoAFragmentThrows() throws {
    let parent = element("div")
    let other = tree.createDocument(language: .xml)
    var copy = tree
    #expect(throws: DOMError.hierarchyRequest) {
      try copy.append([.node(other), .string("text")], to: parent)
    }
  }

  // ChildNode-before.html, from "without any argument" on, in order.
  @Test(arguments: Kind.allCases)
  mutating func before(kind: Kind) throws {
    let (child, markup) = child(kind)
    let parent = element("div")
    try tree.append(child, to: parent)
    try tree.insert([], before: child)
    #expect(tree.childrenMarkup(of: parent) == markup)
    try tree.insert([.string("text")], before: child)
    #expect(tree.childrenMarkup(of: parent) == "text" + markup)

    // "with context object itself as the argument"
    try tree.replaceChildren(of: parent, with: child)
    try tree.insert([.string("text"), .node(child)], before: child)
    #expect(tree.childrenMarkup(of: parent) == "text" + markup)

    // "with context object itself and node as the arguments, switching
    // positions"
    let elementX = element("x")
    try tree.replaceChildren(of: parent, with: [.node(child), .node(elementX)])
    try tree.insert([.node(elementX), .node(child)], before: child)
    #expect(tree.childrenMarkup(of: parent) == "<x></x>" + markup)

    // "with all siblings of child as arguments"
    let elementY = element("y")
    let elementZ = element("z")
    try tree.replaceChildren(of: parent, with: [.node(elementY), .node(child), .node(elementX)])
    try tree.insert([.node(elementX), .node(elementY), .node(elementZ)], before: child)
    #expect(tree.childrenMarkup(of: parent) == "<x></x><y></y><z></z>" + markup)

    // "with some siblings of child as arguments; no changes in tree; viable
    // sibling is first child"
    try tree.replaceChildren(
      of: parent,
      with: [.node(elementX), .node(elementY), .node(elementZ), .node(child)]
    )
    try tree.insert([.node(elementY), .node(elementZ)], before: child)
    #expect(tree.childrenMarkup(of: parent) == "<x></x><y></y><z></z>" + markup)

    // "when pre-insert behaves like prepend"
    try tree.replaceChildren(of: parent, with: [.node(elementX), .node(elementY), .node(child)])
    try tree.insert([.node(elementY), .node(elementX)], before: child)
    #expect(tree.childrenMarkup(of: parent) == "<y></y><x></x>" + markup)

    // "with one sibling of child and text as arguments"
    try tree.replaceChildren(
      of: parent,
      with: [.node(elementX), .string("1"), .node(elementY), .node(child)]
    )
    try tree.insert([.node(elementX), .string("2")], before: child)
    #expect(tree.childrenMarkup(of: parent) == "1<y></y><x></x>2" + markup)
  }

  // ChildNode-before.html: "Element.before() on a child without any parent."
  @Test mutating func beforeWithoutAParentDoesNothing() throws {
    let elementX = element("x")
    let elementY = element("y")
    try tree.insert([.node(elementY)], before: elementX)
    #expect(tree.previousSibling(of: elementX) == nil)
    #expect(tree.parent(of: elementY) == nil)
  }

  // ChildNode-after.html: "with only text as an argument", "with context
  // object itself as the argument", "with all siblings of child as
  // arguments", "with some siblings of child as arguments; no changes in
  // tree", "when pre-insert behaves like append", "with one sibling of child
  // and text as arguments"
  @Test(arguments: Kind.allCases)
  mutating func after(kind: Kind) throws {
    let (child, markup) = child(kind)
    let parent = element("div")
    try tree.append(child, to: parent)
    try tree.insert([.string("text")], after: child)
    #expect(tree.childrenMarkup(of: parent) == markup + "text")

    try tree.replaceChildren(of: parent, with: child)
    try tree.insert([.node(child), .string("text")], after: child)
    #expect(tree.childrenMarkup(of: parent) == markup + "text")

    let elementX = element("x")
    let elementY = element("y")
    let elementZ = element("z")
    try tree.replaceChildren(of: parent, with: [.node(elementX), .node(child), .node(elementY)])
    try tree.insert([.node(elementX), .node(elementY), .node(elementZ)], after: child)
    #expect(tree.childrenMarkup(of: parent) == markup + "<x></x><y></y><z></z>")

    let elementV = element("v")
    try tree.replaceChildren(
      of: parent,
      with: [.node(child), .node(elementX), .node(elementY), .node(elementZ), .node(elementV)]
    )
    try tree.insert([.node(elementX), .node(elementY)], after: child)
    #expect(tree.childrenMarkup(of: parent) == markup + "<x></x><y></y><z></z><v></v>")

    try tree.replaceChildren(of: parent, with: [.node(child), .node(elementX), .node(elementY)])
    try tree.insert([.node(elementY), .node(elementX)], after: child)
    #expect(tree.childrenMarkup(of: parent) == markup + "<y></y><x></x>")

    try tree.replaceChildren(
      of: parent,
      with: [.node(child), .node(elementX), .string("1"), .node(elementY)]
    )
    try tree.insert([.node(elementX), .string("2")], after: child)
    #expect(tree.childrenMarkup(of: parent) == markup + "<x></x>21<y></y>")
  }

  // ChildNode-replaceWith.html: "without any argument", "with only text as an
  // argument", "with sibling of child as arguments", "with one sibling of
  // child and text as arguments", "with one sibling of child and child itself
  // as arguments", "on a parentless child with two elements as arguments"
  @Test(arguments: Kind.allCases)
  mutating func replaceWith(kind: Kind) throws {
    let (child, markup) = child(kind)
    let parent = element("div")
    try tree.append(child, to: parent)
    try tree.replace(child, with: [])
    #expect(tree.childrenMarkup(of: parent).isEmpty)

    try tree.replaceChildren(of: parent, with: child)
    try tree.replace(child, with: [.string("text")])
    #expect(tree.childrenMarkup(of: parent) == "text")

    let elementX = element("x")
    let elementY = element("y")
    let elementZ = element("z")
    try tree.replaceChildren(of: parent, with: [.node(elementY), .node(child)])
    try tree.replace(child, with: [.node(elementX), .node(elementY), .node(elementZ)])
    #expect(tree.childrenMarkup(of: parent) == "<x></x><y></y><z></z>")

    try tree.replaceChildren(of: parent, with: [.node(child), .node(elementX), .string("1")])
    try tree.replace(child, with: [.node(elementX), .string("2")])
    #expect(tree.childrenMarkup(of: parent) == "<x></x>21")

    try tree.replaceChildren(of: parent, with: [.node(child), .node(elementX), .string("text")])
    try tree.replace(child, with: [.node(elementX), .node(child)])
    #expect(tree.childrenMarkup(of: parent) == "<x></x>" + markup + "text")

    let parentless = element("w")
    try tree.replace(parentless, with: [.node(element("a")), .node(element("b"))])
    #expect(tree.parent(of: parentless) == nil)
  }
}
