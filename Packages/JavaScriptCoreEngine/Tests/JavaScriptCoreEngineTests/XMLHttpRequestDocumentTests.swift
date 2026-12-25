import ScriptEngineInterface
import Testing

/// https://xhr.spec.whatwg.org/#document-response
@MainActor
@Suite struct XMLHttpRequestDocumentTests {
  private func page(answering fixture: String, type: String) -> DocumentPage {
    let fetcher = ManualFetcher()
    fetcher.synchronousAnswer = ResourceResponse(
      status: 200, statusText: "OK", headers: [HeaderEntry(name: "Content-Type", value: type)],
      body: Array(Fixture.page(fixture).utf8), urlList: ["https://example.org/dir/\(fixture)"])
    return DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      forms: PageForms(), mimeTypes: PageMIMETypes(), url: "https://example.org/dir/page.html")
  }

  @Test func anXMLResponseIsParsedIntoAnXMLDocumentWhoseScriptsDoNotRun() throws {
    let page = page(answering: "well-formed.xml", type: "application/xml")

    try page.run("xhr-response-xml.js")

    #expect(
      page.messages == [
        "true root urn:example caf\u{e9} true",
        "application/xml https://example.org/dir/well-formed.xml UTF-8 ",
        "undefined",
      ])
  }

  @Test func anXMLResponseThatIsNotWellFormedHasNoDocument() throws {
    let page = page(answering: "malformed.xml", type: "text/xml")

    try page.run("xhr-response-xml-malformed.js")

    #expect(page.messages == ["null true"])
  }
}
