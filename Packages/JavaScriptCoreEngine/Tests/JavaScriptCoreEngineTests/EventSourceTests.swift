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
}
