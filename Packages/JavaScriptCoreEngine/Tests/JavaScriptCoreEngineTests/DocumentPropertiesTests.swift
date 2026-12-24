import ScriptEngineInterface
import Testing

@MainActor
@Suite struct DocumentPropertiesTests {
  @Test func aDocumentGivesItsURLEncodingContentTypeAndDoctype() throws {
    let page = DocumentPage("scripts.html", url: "https://example.org/dir/page.html")

    try page.run("document-properties.js")

    #expect(
      page.messages == [
        "https://example.org/dir/page.html https://example.org/dir/page.html",
        "UTF-8 UTF-8 UTF-8",
        "text/html",
        "true true html \"\" \"\"",
        "null text/html",
      ])
  }
}
