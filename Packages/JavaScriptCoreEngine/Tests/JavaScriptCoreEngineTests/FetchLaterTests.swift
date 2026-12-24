import Testing

@MainActor
@Suite struct FetchLaterTests {
  private func makePage(fetcher: ManualFetcher, timers: ManualTimers? = nil) -> DocumentPage {
    DocumentPage(
      "bindings.html", timers: timers, headerRules: FakeHeaderRules(), urls: PageURLs(),
      fetcher: fetcher, url: "https://example.org/dir/page.html")
  }

  @Test func fetchLaterChecksItsArgumentsAndQueuesARequestNotYetActivated() throws {
    let fetcher = ManualFetcher()
    let page = makePage(fetcher: fetcher)
    try page.run("fetch-later.js")

    #expect(
      page.messages == [
        "TypeError TypeError TypeError RangeError TypeError TypeError",
        "AbortError",
        "false [object FetchLaterResult] TypeError",
        "TypeError false",
      ])
    #expect(fetcher.requests.isEmpty)
  }

  @Test func aRequestGoesOutWhenItsActivateAfterHasPassedUnlessItWasAborted() throws {
    let fetcher = ManualFetcher()
    let timers = ManualTimers()
    let page = makePage(fetcher: fetcher, timers: timers)
    try page.run("fetch-later-activate.js")
    #expect(fetcher.requests.isEmpty)
    timers.runAll()
    try page.run("fetch-later-activate-report.js")

    #expect(page.messages == ["true true false"])
    #expect(
      fetcher.requests.map(\.url) == ["https://example.org/later", "https://example.org/never"])
    #expect(fetcher.requests.first?.method == "POST")
    #expect(fetcher.requests.first?.body == Array("hi".utf8))
  }

  @Test func pendingRequestsShareTheirOriginsQuotaUntilTheyAreAborted() throws {
    let fetcher = ManualFetcher()
    let page = makePage(fetcher: fetcher)
    try page.run("fetch-later-quota.js")

    #expect(
      page.messages == [
        "QuotaExceededError 12 72 QuotaExceededError 12 23 none",
        "none",
      ])
  }

  @Test func aDocumentsPendingRequestsGoOutWhenItUnloads() throws {
    let fetcher = ManualFetcher()
    let page = makePage(fetcher: fetcher)
    try page.run("fetch-later-unload.js")

    #expect(page.messages == ["false"])
    #expect(
      fetcher.requests.map(\.url) == [
        "https://example.org/on-unload", "https://example.org/also",
      ])
  }
}
