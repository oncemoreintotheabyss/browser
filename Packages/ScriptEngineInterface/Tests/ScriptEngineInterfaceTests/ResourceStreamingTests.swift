import ScriptEngineInterface
import Testing

/// A fetcher that keeps each request's completion until the test answers it, and has only
/// the whole-body `fetch`: its streamed fetches are the protocol's default.
@MainActor
private final class LaterFetcher: ResourceFetching {
  var completions: [@MainActor (ResourceResponse?) -> Void] = []

  func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    completions.append(completion)
  }

  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    nil
  }

  func answer(_ response: ResourceResponse?) {
    for completion in completions {
      completion(response)
    }
    completions = []
  }
}

@MainActor
@Suite struct ResourceStreamingTests {
  private let request = ResourceRequest(url: "https://example.org/")

  private func response(body: [UInt8]) -> ResourceResponse {
    ResourceResponse(status: 200, body: body, urlList: ["https://example.org/"])
  }

  @Test func aStreamedFetchAnswersWithTheHeadAndAnEmptyBody() {
    let fetcher = LaterFetcher()
    var answered: StreamedResourceResponse?
    _ = fetcher.fetchStreaming(request) { answered = $0 }

    fetcher.answer(response(body: [1, 2, 3]))

    #expect(answered?.head.status == 200)
    #expect(answered?.head.body == [])
  }

  @Test func theBodyIsReadAsOnePieceThenItsEnd() {
    let fetcher = LaterFetcher()
    var answered: StreamedResourceResponse?
    _ = fetcher.fetchStreaming(request) { answered = $0 }
    fetcher.answer(response(body: [1, 2, 3]))
    var pieces: [ResourceBodyPiece] = []

    answered?.body.read { pieces.append($0) }
    answered?.body.read { pieces.append($0) }

    #expect(pieces == [.bytes([1, 2, 3]), .end])
  }

  @Test func anEmptyBodyIsReadAsItsEnd() {
    let fetcher = LaterFetcher()
    var answered: StreamedResourceResponse?
    _ = fetcher.fetchStreaming(request) { answered = $0 }
    fetcher.answer(response(body: []))
    var pieces: [ResourceBodyPiece] = []

    answered?.body.read { pieces.append($0) }

    #expect(pieces == [.end])
  }

  @Test func aNetworkErrorAnswersNil() {
    let fetcher = LaterFetcher()
    var answers = 0
    var answered: StreamedResourceResponse?
    _ = fetcher.fetchStreaming(request) {
      answers += 1
      answered = $0
    }

    fetcher.answer(nil)

    #expect(answers == 1)
    #expect(answered == nil)
  }

  @Test func aCancelledFetchIsNeverAnswered() {
    let fetcher = LaterFetcher()
    var answers = 0
    let fetch = fetcher.fetchStreaming(request) { _ in answers += 1 }

    fetch.cancel()
    fetcher.answer(response(body: [1]))

    #expect(answers == 0)
  }

  @Test func cancellingTheFetchAfterItsAnswerCancelsItsBody() {
    let fetcher = LaterFetcher()
    var answered: StreamedResourceResponse?
    let fetch = fetcher.fetchStreaming(request) { answered = $0 }
    fetcher.answer(response(body: [1]))
    var pieces: [ResourceBodyPiece] = []

    fetch.cancel()
    answered?.body.read { pieces.append($0) }

    #expect(pieces.isEmpty)
  }

  @Test func aCancelledBodyAnswersNoMoreReads() {
    let fetcher = LaterFetcher()
    var answered: StreamedResourceResponse?
    _ = fetcher.fetchStreaming(request) { answered = $0 }
    fetcher.answer(response(body: [1]))
    var pieces: [ResourceBodyPiece] = []

    answered?.body.cancel()
    answered?.body.read { pieces.append($0) }

    #expect(pieces.isEmpty)
  }
}
