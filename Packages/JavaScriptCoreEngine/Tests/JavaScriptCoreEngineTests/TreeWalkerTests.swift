import Testing

@MainActor
@Suite struct TreeWalkerTests {
  @Test func aTreeWalkerMovesThroughTheFilteredTree() throws {
    let page = DocumentPage("bindings.html")
    try page.run("tree-walker.js")

    #expect(
      page.messages == [
        "[object TreeWalker] true true null true",
        "P,#text,B,#text,#comment,P,#text,SPAN,#text",
        "SPAN,#text,P,#comment,#text,B,#text,P,DIV true",
        "P P null SPAN",
        "DIV SPAN P",
        "B,SPAN SPAN",
        "#text B",
        "TypeError",
      ]
    )
  }
}
