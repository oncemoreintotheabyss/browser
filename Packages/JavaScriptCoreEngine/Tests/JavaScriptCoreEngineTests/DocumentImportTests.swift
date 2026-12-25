import Testing

@MainActor
@Suite struct DocumentImportTests {
  @Test func documentsImportAdoptAndCreateNodesOfEveryKind() throws {
    let page = DocumentPage("bindings.html")

    try page.run("document-import.js")

    #expect(
      page.messages == [
        "svg null",
        "true 2 true",
        "0",
        "NotSupportedError",
        "1 1 0",
        "2",
        "true true null 1",
        "NotSupportedError",
        "0",
        "true xml-stylesheet href='a.css' xml-stylesheet",
        "InvalidCharacterError",
        "InvalidCharacterError",
        "true a < b #cdata-section 4",
        "NotSupportedError",
        "InvalidCharacterError",
      ])
  }
}
