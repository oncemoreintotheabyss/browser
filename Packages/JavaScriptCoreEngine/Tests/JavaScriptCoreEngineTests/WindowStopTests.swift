import Testing

/// `window.stop()` ending the fetches of the document's scripts.
@MainActor
@Suite struct WindowStopTests {
  private let fetcher = StreamingFetcher()
  private let timers = ManualTimers()

  private func page() -> DocumentPage {
    DocumentPage(
      "bindings.html", timers: timers, headerRules: FakeHeaderRules(), urls: PageURLs(),
      fetcher: fetcher, forms: PageForms(), mimeTypes: PageMIMETypes(),
      url: "https://example.org/dir/page.html")
  }

  @Test func theFetchesInFlightAreAbortedAndTheOthersAreNot() throws {
    let page = page()
    try page.run("window-stop.js")
    fetcher.answer(0)
    fetcher.fetches[0].body.give(.bytes(Array("all".utf8)))
    fetcher.fetches[0].body.give(.end)
    fetcher.answer(2)
    try page.run("window-stop-call.js")
    timers.runAll()

    #expect(
      page.messages == [
        "done all", "stopped", "waiting AbortError", "reading AbortError",
        "stopped readystatechange 4", "stopped abort 4", "stopped loadend 4", "stream error 2",
      ])
    #expect(fetcher.fetches.map(\.isCancelled) == [false, true, false, true, true, true])
    #expect(fetcher.fetches[2].body.isCancelled)
  }

  @Test func aFramesFetchesAreStoppedToo() throws {
    let page = page()
    try page.run("window-stop-frame.js")

    #expect(page.messages == ["frame AbortError"])
    #expect(fetcher.fetches.map(\.isCancelled) == [true])
  }
}
