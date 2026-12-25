import Testing

@MainActor
@Suite struct DOMParserTests {
  @Test func parseFromStringMakesADocumentOfItsOwn() throws {
    let page = DocumentPage("bindings.html")
    try page.run("dom-parser.js")

    #expect(
      page.messages == [
        "true true t hi null",
        "application/xml root null 2 1",
        "a.js",
        "image/svg+xml http://www.w3.org/2000/svg circle",
        "text/xml application/xhtml+xml",
        "1 parsererror http://www.mozilla.org/newlayout/xml/parsererror.xml",
        "TypeError",
      ])
  }
}
