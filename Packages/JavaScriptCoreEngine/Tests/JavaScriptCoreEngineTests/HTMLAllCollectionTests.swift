import Testing

@MainActor
@Suite struct HTMLAllCollectionTests {
  @Test func documentAllHoldsTheDocumentsElementsLive() throws {
    let page = DocumentPage("all-collection.html")
    try page.run("all-collection.js")

    #expect(
      page.messages == [
        "true [object HTMLAllCollection] 9",
        "html html head true undefined",
        "first first img null undefined",
        "true 2 2 2",
        "true true true false 9",
        "10 span number",
        "TypeError",
        "4",
      ])
  }
}
