import ScriptEngineInterface
import Testing

@testable import WPTTestharness

@MainActor
@Suite struct PageFetchesTests {
  private let request = ResourceRequest(url: "https://example.org/")

  /// A streamed fetch through `fetches`, answered, its response kept in `answered`.
  private func answeredFetch(
    _ fetches: PageFetches, _ fetcher: ScriptedStreamingFetcher
  ) async -> (StreamedResourceResponse?, any ResourceFetchCancelling) {
    var answered: StreamedResourceResponse?
    let fetch = fetches.fetchStreaming(request) { answered = $0 }
    fetcher.answer()
    await fetches.deliverNext()
    return (answered, fetch)
  }

  @Test func theFetcherDecidesWhatIsBlockedAsMixedContent() {
    let fetches = PageFetches(fetcher: PathEchoFetcher())

    #expect(fetches.blocksAsMixedContent("http://example.org/"))
    #expect(!fetches.blocksAsMixedContent("https://example.org/"))
  }

  @Test func aStreamedFetchsAnswerWaitsForItsTask() async {
    let fetcher = ScriptedStreamingFetcher()
    let fetches = PageFetches(fetcher: fetcher)
    var answered: StreamedResourceResponse?
    _ = fetches.fetchStreaming(request) { answered = $0 }
    #expect(fetches.isBusy)

    fetcher.answer()
    #expect(answered == nil)
    await fetches.deliverNext()

    #expect(answered?.head.status == 200)
    #expect(!fetches.isBusy)
  }

  @Test func aBodyReadsAnswerWaitsForItsTask() async {
    let fetcher = ScriptedStreamingFetcher()
    let fetches = PageFetches(fetcher: fetcher)
    let (answered, _) = await answeredFetch(fetches, fetcher)
    var pieces: [ResourceBodyPiece] = []

    answered?.body.read { pieces.append($0) }
    #expect(fetches.isBusy)
    fetcher.body.give(.bytes([1, 2]))
    #expect(pieces.isEmpty)
    await fetches.deliverNext()

    #expect(pieces == [.bytes([1, 2])])
    #expect(!fetches.isBusy)
  }

  @Test func cancellingAFetchBeforeItsAnswerLeavesThePageIdle() {
    let fetcher = ScriptedStreamingFetcher()
    let fetches = PageFetches(fetcher: fetcher)
    var answers = 0
    let fetch = fetches.fetchStreaming(request) { _ in answers += 1 }
    let inner = fetcher.fetches[0]

    fetch.cancel()
    fetcher.answer()

    #expect(inner.isCancelled)
    #expect(!fetches.isBusy)
    #expect(answers == 0)
  }

  @Test func cancellingAFetchWithAReadPendingLeavesThePageIdle() async {
    let fetcher = ScriptedStreamingFetcher()
    let fetches = PageFetches(fetcher: fetcher)
    let (answered, fetch) = await answeredFetch(fetches, fetcher)
    var pieces: [ResourceBodyPiece] = []
    answered?.body.read { pieces.append($0) }

    fetch.cancel()
    fetcher.body.give(.bytes([1]))

    #expect(fetcher.body.isCancelled)
    #expect(!fetches.isBusy)
    #expect(pieces.isEmpty)
  }

  @Test func cancellingABodyDropsItsQueuedAnswer() async {
    let fetcher = ScriptedStreamingFetcher()
    let fetches = PageFetches(fetcher: fetcher)
    let (answered, _) = await answeredFetch(fetches, fetcher)
    var pieces: [ResourceBodyPiece] = []
    answered?.body.read { pieces.append($0) }
    fetcher.body.give(.bytes([1]))

    answered?.body.cancel()
    await fetches.deliverNext()

    #expect(fetcher.body.isCancelled)
    #expect(!fetches.isBusy)
    #expect(pieces.isEmpty)
  }

  @Test func theTimeAYieldToAnswersTakesIsAWaitForTheNetwork() async {
    let clock = ManualWallClock()
    let fetches = PageFetches(fetcher: ClockedFetcher(clock: clock), wallClock: clock)
    var waited: [Duration] = []
    fetches.onWaited = { waited.append($0) }
    fetches.fetch(request) { _ in }

    await fetches.yieldToAnswers()

    #expect(waited == [.milliseconds(1500)])
    #expect(fetches.hasAnswer)
  }
}
