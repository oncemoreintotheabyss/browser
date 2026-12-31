import Testing

@MainActor
@Suite struct EventSourceTests {
  @Test func aSourceResolvesItsURLAndClosesAndAMessageEventHoldsItsInit() throws {
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: ManualFetcher(),
      url: "https://example.org/dir/page.html")
    try page.run("event-source.js")

    #expect(
      page.messages == [
        "[object MessageEvent] 1 https://example.org 7 null 0",
        "[object EventSource] https://example.org/dir/stream 0 false 2",
        "2",
        "SyntaxError",
      ]
    )
  }

  /// Its `Last-Event-ID` header is the user agent's, not the author's, so it needs no CORS
  /// preflight.
  @Test func aSourceSendsARequestThatIsNotUnsafe() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      url: "https://example.org/dir/page.html")
    try page.run("event-source-unsafe.js")

    #expect(fetcher.requests.map(\.isUnsafeRequest) == [false, true, true])
  }

  @Test func aNetworkErrorFailsACrossOriginSourceAndReconnectsASameOriginOne() throws {
    let fetcher = ManualFetcher()
    let timers = ManualTimers()
    let page = DocumentPage(
      "bindings.html", timers: timers, headerRules: FakeHeaderRules(), urls: PageURLs(),
      fetcher: fetcher, url: "https://example.org/dir/page.html")
    try page.run("event-source-futile.js")
    fetcher.answer(0, with: nil)
    fetcher.answer(1, with: nil)
    timers.runAll()

    #expect(page.messages == ["https://other.example/stream 2, /stream 0"])
  }
}
