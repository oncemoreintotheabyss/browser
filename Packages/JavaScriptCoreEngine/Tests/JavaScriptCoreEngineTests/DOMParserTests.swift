import Testing

@MainActor
@Suite struct DOMParserTests {
  @Test func parseFromStringMakesADocumentOfItsOwn() throws {
    let page = DocumentPage("bindings.html")
    try page.run("dom-parser.js")

    #expect(page.messages == ["true true t hi null", "NotSupportedError"])
  }
}
