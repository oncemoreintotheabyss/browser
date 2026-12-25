import Testing

@MainActor
@Suite struct AttributeNodeTests {
  @Test func elementsHaveTheirAttributesAsAttrNodesInANamedNodeMap() throws {
    let page = DocumentPage("bindings.html")

    try page.run("attribute-nodes.js")

    #expect(
      page.messages == [
        "true true 2",
        "true true 2 id first true",
        "true true true 1",
        "undefined null null 0,1",
        "id=first data-x=1",
        "second second second id id null null",
        "true null true 0 false",
        "title  null",
        "null hello true",
        "true null hello again",
        "InUseAttributeError",
        "xlink href #a true",
        "true null #a 3",
        "NotFoundError",
        "1 false",
        "NotFoundError",
        "true 2",
        "InvalidCharacterError",
      ])
  }
}
