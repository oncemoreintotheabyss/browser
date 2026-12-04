import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/Element-insertAdjacentElement.html and
// Element-insertAdjacentText.html. Each test carries the upstream test's
// name. Upstream runs each case for an element in the body (`target`) and one
// in a div (`target2`); one is enough here.
@Suite struct InsertAdjacentTests {
  var tree = DOMTree()
  let fixture: HTMLDocumentFixture
  let target: NodeID

  init() throws {
    fixture = try HTMLDocumentFixture(in: &tree)
    target = try tree.createElement("div", in: fixture.document)
    try tree.append(target, to: fixture.body)
  }

  mutating func span() throws -> NodeID {
    try tree.createElement("span", in: fixture.document)
  }

  // "Inserting to an invalid location should cause a Syntax Error exception"
  @Test mutating func anInvalidPositionThrows() throws {
    let span = try span()
    var copy = tree
    #expect(throws: DOMError.syntax) {
      try copy.insertAdjacentElement(span, position: "test", relativeTo: target)
    }
    #expect(throws: DOMError.syntax) {
      try copy.insertAdjacentText("text", position: "test", relativeTo: target)
    }
  }

  // "Inserted element should be target element's previous sibling for
  // 'beforebegin' case", and the same for 'afterbegin', 'beforeend', and
  // 'afterend'. Positions are matched without regard to ASCII case.
  @Test mutating func insertAdjacentElement() throws {
    let spans = try (0..<4).map { _ in try span() }
    let positions = ["beforebegin", "AfterBegin", "beforeend", "afterend"]
    for (span, position) in zip(spans, positions) {
      let inserted = try tree.insertAdjacentElement(span, position: position, relativeTo: target)
      #expect(inserted == span)
    }
    #expect(tree.previousSibling(of: target) == spans[0])
    #expect(tree.firstChild(of: target) == spans[1])
    #expect(tree.lastChild(of: target) == spans[2])
    #expect(tree.nextSibling(of: target) == spans[3])
  }

  // Without a parent, 'beforebegin' and 'afterend' insert nothing and return
  // null.
  @Test mutating func aParentlessTargetHasNoOutside() throws {
    let parentless = try span()
    let span = try span()
    let inserted = try tree.insertAdjacentElement(
      span, position: "beforebegin", relativeTo: parentless)
    #expect(inserted == nil)
    #expect(tree.parent(of: span) == nil)
  }

  // "Adding more than one child to document should cause a
  // HierarchyRequestError exception"
  @Test mutating func aSecondElementInTheDocumentThrows() throws {
    let html = fixture.documentElement
    let span = try span()
    var copy = tree
    #expect(throws: DOMError.hierarchyRequest) {
      try copy.insertAdjacentElement(span, position: "beforebegin", relativeTo: html)
    }
    #expect(throws: DOMError.hierarchyRequest) {
      try copy.insertAdjacentElement(span, position: "afterend", relativeTo: html)
    }
    let inserted = try tree.insertAdjacentElement(span, position: "afterbegin", relativeTo: html)
    #expect(inserted == span)
    #expect(tree.firstChild(of: html) == span)
  }

  // "Inserted text node should be target element's previous sibling for
  // 'beforebegin' case", and the same for the other three.
  @Test mutating func insertAdjacentText() throws {
    try tree.insertAdjacentText("test1", position: "beforebegin", relativeTo: target)
    try tree.insertAdjacentText("test2", position: "afterbegin", relativeTo: target)
    try tree.insertAdjacentText("test3", position: "beforeend", relativeTo: target)
    try tree.insertAdjacentText("test4", position: "afterend", relativeTo: target)
    #expect(tree.previousSibling(of: target).flatMap { tree.data(of: $0) } == "test1")
    #expect(tree.firstChild(of: target).flatMap { tree.data(of: $0) } == "test2")
    #expect(tree.lastChild(of: target).flatMap { tree.data(of: $0) } == "test3")
    #expect(tree.nextSibling(of: target).flatMap { tree.data(of: $0) } == "test4")
  }
}
