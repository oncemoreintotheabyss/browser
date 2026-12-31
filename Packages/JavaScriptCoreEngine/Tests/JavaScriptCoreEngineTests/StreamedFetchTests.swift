import ScriptEngineInterface
import Testing

@MainActor
@Suite struct StreamedFetchTests {
  private func makePage(fetcher: StreamingFetcher) throws -> DocumentPage {
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      url: "https://example.org/dir/page.html")
    try page.run("fetch-stream.js")
    return page
  }

  @Test func aResponseBodyIsReadAPieceAtATimeAsItsStreamPulls() throws {
    let fetcher = StreamingFetcher()
    let page = try makePage(fetcher: fetcher)
    let body = fetcher.fetches[0].body

    fetcher.answer(0)
    #expect(body.reads.count == 1)
    body.give(.bytes([1, 2]))
    body.give(.bytes([3]))
    body.give(.end)

    #expect(
      page.messages == ["early AbortError", "answered false", "piece 1,2", "piece 3", "done"])
  }

  @Test func abortingAfterTheAnswerErrorsTheBodyAndCancelsIt() throws {
    let fetcher = StreamingFetcher()
    let page = try makePage(fetcher: fetcher)
    let forever = fetcher.fetches[1]

    fetcher.answer(1)
    try page.run("fetch-stream-abort.js")

    #expect(page.messages.contains("forever answered"))
    #expect(page.messages.contains("body AbortError"))
    #expect(forever.body.isCancelled)
  }

  @Test func anAbortedBodyRejectsEveryReadWithTheReason() throws {
    let fetcher = StreamingFetcher()
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      url: "https://example.org/dir/page.html")
    try page.run("fetch-stream-abort-twice.js")

    fetcher.answer(0)

    #expect(page.messages == ["AbortError", "AbortError"])
  }

  @Test func abortingBeforeTheAnswerCancelsTheFetch() throws {
    let fetcher = StreamingFetcher()
    let page = try makePage(fetcher: fetcher)

    #expect(fetcher.fetches[2].isCancelled)
    #expect(page.messages.contains("early AbortError"))
  }

  @Test func aNullBodyCancelsTheBodyThePageAnsweredWith() throws {
    let fetcher = StreamingFetcher()
    let page = try makePage(fetcher: fetcher)

    fetcher.answer(3)

    #expect(fetcher.fetches[3].body.isCancelled)
    #expect(page.messages.contains("head null"))
  }

  @Test func aFetchThatGetsAResponseAddsAResourceTimingEntry() throws {
    let fetcher = StreamingFetcher()
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      url: "https://example.org/dir/page.html")
    try page.run("performance-entries.js")

    fetcher.answer(0)

    #expect(
      page.messages == ["before 0", "after 1 true resource fetch true true true 1 1 0"])
  }

  @Test func anOpaqueResponsesFetchGoesOnUntilItIsAborted() throws {
    let fetcher = StreamingFetcher()
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      url: "https://example.org/dir/page.html")
    try page.run("fetch-stream-opaque.js")
    let body = fetcher.fetches[0].body

    fetcher.answer(0, type: "opaque")
    #expect(page.messages == ["opaque opaque null"])
    #expect(!body.isCancelled)

    try page.run("fetch-stream-opaque-abort.js")
    #expect(body.isCancelled)
  }
}
