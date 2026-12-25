import ScriptEngineInterface
import Testing

@MainActor
@Suite struct DocumentCookieTests {
  @Test func theWindowsDocumentReadsAndWritesThePagesCookies() throws {
    let cookies = FakeDocumentCookies()
    let page = DocumentPage(
      "bindings.html", documentCookies: cookies, url: "https://example.org/dir/page.html")
    try page.run("document-cookie.js")

    #expect(page.messages == [#"function function """#, "a=1; b=2", #""""#])
    #expect(cookies.received == ["a=1; path=/", "b=2"])
    #expect(Set(cookies.urls) == ["https://example.org/dir/page.html"])
  }

  @Test func aDocumentWhoseURLIsNotHTTPIsCookieAverse() throws {
    let cookies = FakeDocumentCookies()
    let page = DocumentPage("bindings.html", documentCookies: cookies, url: "about:blank")
    try page.run("document-cookie.js")

    #expect(page.messages == [#"function function """#, "", #""""#])
    #expect(cookies.received.isEmpty)
  }

  @Test func withoutThePagesCookiesTheAttributeReadsEmpty() throws {
    let page = DocumentPage("bindings.html", url: "https://example.org/dir/page.html")
    try page.run("document-cookie.js")

    #expect(page.messages == [#"function function """#, "", #""""#])
  }
}
