import ScriptEngineInterface
import Testing

@MainActor
@Suite struct DOMImplementationTests {
  @Test func aDocumentsImplementationCreatesDoctypesAndDocuments() throws {
    let page = DocumentPage("scripts.html")

    try page.run("dom-implementation.js")

    #expect(
      page.messages == [
        "true true true",
        "svg -//W3C//DTD SVG 1.1//EN svg11.dtd true",
        "InvalidCharacterError",
        "text/html html html head A title body 2",
        "0",
        "image/svg+xml true http://www.w3.org/2000/svg true",
        "application/xml 0",
      ])
  }
}
