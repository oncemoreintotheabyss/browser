import DOM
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

  @Test func aFramesDocumentNamesItsOriginAndThoseItIsFramedIn() throws {
    let cookies = FakeDocumentCookies()
    let frames = ManualFrames()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), documentCookies: cookies, frames: frames,
      url: "https://example.org/dir/page.html")
    let pageOrigin = DocumentOrigin.tuple("https://example.org")
    page.host.tree.dom.setOrigin(pageOrigin, of: try #require(page.host.document))
    try page.run("frame-src.js")
    let frameOrigin = DocumentOrigin.tuple("https://example.com")
    try frames.load(
      0, page: "bindings.html", url: "https://example.com/child.html",
      script: "document-cookie.js", origin: frameOrigin)

    #expect(Set(cookies.origins) == [[frameOrigin, pageOrigin]])
  }

  @Test func withoutThePagesCookiesTheAttributeReadsEmpty() throws {
    let page = DocumentPage("bindings.html", url: "https://example.org/dir/page.html")
    try page.run("document-cookie.js")

    #expect(page.messages == [#"function function """#, "", #""""#])
  }
}
