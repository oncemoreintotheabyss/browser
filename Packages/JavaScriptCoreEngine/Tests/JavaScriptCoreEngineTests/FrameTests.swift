import Testing

@MainActor
@Suite struct FrameTests {
  @Test func anIframeAScriptInsertsGetsAnAboutBlankWindowUntilItIsRemoved() throws {
    let page = DocumentPage("bindings.html")
    try page.run("frames.js")

    #expect(
      page.messages == [
        "true null null 0",
        "true true true true 1",
        "true true true true",
        "true body true true",
        "null null null null 0 body",
        "2 true true",
      ]
    )
  }

  @Test func aChildWindowResolvesURLsAgainstItsCreatorsBaseURL() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      url: "https://example.org/dir/page.html")
    try page.run("frame-beacon.js")

    #expect(page.messages == ["about:blank true"])
    #expect(fetcher.requests.map(\.url) == ["https://example.org/dir/beacon"])
  }

  @Test func objectsMadeInOneRealmPassAnotherRealmsBrandChecks() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      forms: PageForms(), url: "https://example.org/dir/page.html")
    try page.run("frame-bodies.js")

    #expect(page.messages == ["true true true true 2 5"])
    let bodies = fetcher.requests.map { String(decoding: $0.body ?? [], as: UTF8.self) }
    #expect(bodies.count == 4)
    #expect(bodies.first == "hi")
    #expect(bodies.dropFirst().first == "blob")
    #expect(bodies.dropFirst(2).first?.contains("name=\"a\"\r\n\r\nb\r\n") == true)
    #expect(bodies.last == "x=y")
  }
}
