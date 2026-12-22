import ScriptEngineInterface
import Testing

@MainActor
@Suite struct KeepaliveQuotaTests {
  @Test func keepaliveFetchesInFlightShareTheQuotaUntilTheirBodiesEnd() throws {
    let fetcher = StreamingFetcher()
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      url: "https://example.org/dir/page.html")
    try page.run("fetch-keepalive-quota.js")
    #expect(page.messages == ["over TypeError"])

    fetcher.answer(0)
    fetcher.answer(1)
    fetcher.fetches[0].body.give(.end)
    try page.run("fetch-keepalive-quota-later.js")

    #expect(page.messages == ["over TypeError", "fits answered", "most read"])
    #expect(
      fetcher.fetches.map(\.request.url) == [
        "https://example.org/most", "https://example.org/fits", "https://example.org/again",
      ])
  }
}
