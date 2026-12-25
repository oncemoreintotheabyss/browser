import Testing

@MainActor
@Suite struct BaseURLTests {
  @Test func urlsResolveAgainstThePagesDocumentBaseURL() throws {
    let page = DocumentPage(
      "base.html", headerRules: FakeHeaderRules(), urls: PageURLs(),
      url: "https://example.org/dir/page.html", baseURLs: PageBaseURLs())

    try page.run("base-url.js")

    #expect(
      page.messages == [
        "https://example.org/dir/assets/ https://example.org/dir/assets/",
        "https://example.org/dir/assets/logo.png https://example.org/dir/assets/data.json",
        "https://cdn.example/v2/ https://cdn.example/v2/logo.png",
        "https://example.org/dir/page.html https://example.org/dir/data.json",
      ])
  }

  @Test func withoutThePagesBaseURLsBaseElementsAreNotRead() throws {
    let page = DocumentPage(
      "base.html", headerRules: FakeHeaderRules(), urls: PageURLs(),
      url: "https://example.org/dir/page.html")

    try page.run("base-url.js")

    #expect(
      page.messages.first == "https://example.org/dir/page.html https://example.org/dir/page.html")
  }
}
