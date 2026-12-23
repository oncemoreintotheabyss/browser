import Testing

@MainActor
@Suite struct AbortedDocumentTests {
  @Test func aDetachedWindowsRequestFiresNothingMoreWhenItIsAnswered() throws {
    let fetcher = ManualFetcher()
    let timers = ManualTimers()
    let page = DocumentPage(
      "bindings.html", timers: timers, headerRules: FakeHeaderRules(), urls: PageURLs(),
      fetcher: fetcher, url: "https://example.org/dir/page.html")
    try page.run("frame-xhr-detached.js")
    fetcher.answer(0, with: nil)
    timers.runAll()
    try page.run("frame-messages-report.js")

    #expect(page.messages == ["readystatechange,loadstart"])
  }
}
