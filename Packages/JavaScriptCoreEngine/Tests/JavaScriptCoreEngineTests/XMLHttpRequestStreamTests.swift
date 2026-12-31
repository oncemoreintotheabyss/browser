import ScriptEngineInterface
import Testing

/// `XMLHttpRequest` reading its response's body as it arrives, by the page's streaming
/// fetcher.
@MainActor
@Suite struct XMLHttpRequestStreamTests {
  private let fetcher = StreamingFetcher()

  /// A page whose script has sent one request, answered with its head: its messages so far
  /// are the first two states'.
  private func pageLoading(timers: ManualTimers? = nil) throws -> DocumentPage {
    let page = DocumentPage(
      "bindings.html", timers: timers, headerRules: FakeHeaderRules(), urls: PageURLs(),
      fetcher: fetcher, forms: PageForms(), mimeTypes: PageMIMETypes(),
      url: "https://example.org/dir/page.html")
    try page.run("xhr-stream.js")
    fetcher.answer(0)
    return page
  }

  private var body: StreamingFetcher.Body { fetcher.fetches[0].body }

  @Test func theFirstPieceShowsBeforeTheBodyEnds() throws {
    let page = try pageLoading()
    body.give(.bytes(Array("one".utf8)))

    #expect(page.messages == ["state 1 ", "state 2 ", "state 3 one", "progress 3 0"])
    #expect(body.reads.count == 1)
  }

  @Test func aLaterPieceFiresTheEventsAgain() throws {
    let page = try pageLoading()
    body.give(.bytes(Array("one".utf8)))
    try page.run("xhr-stream-later.js")
    body.give(.bytes(Array(" two".utf8)))

    #expect(page.messages.dropFirst(4) == ["state 3 one two", "progress 7 0"])
  }

  /// Two pieces within 50 ms fire one round of events; the end tells the rest.
  @Test func piecesThatComeQuicklyFireNoEventsOfTheirOwn() throws {
    let page = try pageLoading()
    body.give(.bytes(Array("one".utf8)))
    body.give(.bytes(Array(" two".utf8)))
    body.give(.end)

    #expect(
      page.messages.dropFirst(4) == [
        "progress 7 0", "state 4 one two", "load 7 0", "loadend 7 0",
      ])
  }

  @Test func theEndFiresNoProgressThatTheLastPieceAlreadyTold() throws {
    let page = try pageLoading()
    body.give(.bytes(Array("one".utf8)))
    body.give(.end)

    #expect(page.messages.dropFirst(4) == ["state 4 one", "load 3 0", "loadend 3 0"])
  }

  @Test func aBodyThatFailsIsANetworkError() throws {
    let page = try pageLoading()
    body.give(.bytes(Array("one".utf8)))
    body.give(.failure)

    #expect(page.messages.dropFirst(4) == ["state 4 ", "error 0 0", "loadend 0 0"])
  }

  @Test func abortingALoadingRequestCancelsItsBody() throws {
    let page = try pageLoading()
    body.give(.bytes(Array("one".utf8)))
    try page.run("xhr-stream-abort.js")

    #expect(page.messages.dropFirst(4) == ["state 4 ", "abort 0 0", "loadend 0 0"])
    #expect(body.isCancelled)
  }

  @Test func theTimeoutCoversTheBody() throws {
    let timers = ManualTimers()
    let page = try pageLoading(timers: timers)
    body.give(.bytes(Array("one".utf8)))
    try page.run("xhr-stream-timeout.js")
    timers.runAll()

    #expect(page.messages.dropFirst(4) == ["state 4 ", "timeout 0 0", "loadend 0 0"])
    #expect(body.isCancelled)
  }
}
