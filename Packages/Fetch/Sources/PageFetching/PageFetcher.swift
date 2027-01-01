public import Dispatch
public import Fetch
public import ScriptEngineInterface
import WebURL

/// A page's fetches over a `Fetcher`: `fetch()`, `XMLHttpRequest`, and what its elements load,
/// behind `ScriptEngineInterface`'s seam.
///
/// Each request goes out from the page's `RequestClient`, or from that of the frame's document
/// that made it, and each answer is what scripts may see of the response.
@MainActor
public final class PageFetcher: ResourceFetching {
  /// Runs an answer as one of the page's tasks, now or later.
  public typealias TaskRunner = @MainActor (@escaping @MainActor () -> Void) -> Void

  /// Whether a safe request whose body failed with an error goes out once more, asked as it
  /// fails.
  public typealias BodyRetry = @Sendable (_ error: any Error, _ url: String?) -> Bool

  private let fetcher: Fetcher
  private let client: RequestClient
  private let requests: PageRequests
  private let responses: PageResponses
  private let runTask: TaskRunner

  /// The fetches that have no answer yet, and the bodies scripts still hold.
  private var unanswered: [ObjectIdentifier: PageFetch] = [:]
  private var bodies: [WeakBody] = []

  /// How long a synchronous request may block the main thread before it is a network error.
  public static let synchronousTimeLimit = DispatchTimeInterval.seconds(60)

  /// A fetcher for the page whose requests have `client`, which says its URL, origin, and
  /// policies. `runTask` runs each answer.
  public init(
    fetcher: Fetcher, client: RequestClient, translation: PageURLTranslation = .none,
    retriesBody: @escaping BodyRetry = { _, _ in false },
    runTask: @escaping TaskRunner = { $0() }
  ) {
    self.fetcher = fetcher
    self.client = client
    requests = PageRequests(client: client, translation: translation)
    responses = PageResponses(
      fetcher: fetcher, translation: translation, retriesBody: retriesBody)
    self.runTask = runTask
  }

  /// Whether `Fetcher` would block a request from the page to `url` as mixed content: a
  /// beacon from an `https` page to an `http` URL, which `sendBeacon()` then does not send.
  public func blocksAsMixedContent(_ url: String) -> Bool {
    guard let parsed = WebURL(url) else { return false }
    return client.mixedContent.shouldBlockRequest(
      currentURL: parsed, destination: .none, isTopLevelNavigation: false)
  }

  public func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    guard let request = requests.request(for: request) else {
      completion(nil)
      return
    }
    start(PageFetch()) { [responses, runTask] in
      let response = await responses.whole(request)
      guard !Task.isCancelled else { return }
      runTask { completion(response) }
    }
  }

  /// Answers with the head as soon as `Fetcher` has it, and the body read from the
  /// connection only as the page reads it. Cancelling cancels the fetch's task, or drops the
  /// body, either of which closes the connection.
  public func fetchStreaming(
    _ request: ResourceRequest,
    completion: @escaping @MainActor (StreamedResourceResponse?) -> Void
  ) -> any ResourceFetchCancelling {
    let fetch = PageFetch()
    guard let request = requests.request(for: request) else {
      completion(nil)
      return fetch
    }
    start(fetch) { [weak self, responses, runTask] in
      let (head, readAhead) = await responses.readingAhead(request)
      guard !Task.isCancelled else {
        readAhead.cancel()
        return
      }
      guard let head else {
        runTask { completion(nil) }
        return
      }
      let body = PageResponseBody(readAhead, runTask: runTask)
      fetch.body = body
      self?.keep(body)
      runTask { completion(StreamedResourceResponse(head: head, body: body)) }
    }
    return fetch
  }

  /// Cancels every fetch of a page that is closed or navigated away from: none is answered,
  /// and their connections close.
  public func cancelAll() {
    for fetch in unanswered.values { fetch.cancel() }
    for body in bodies { body.body?.cancel() }
    unanswered = [:]
    bodies = []
  }

  /// Runs `steps` as `fetch`'s task, which holds the fetch until they end, so that no other
  /// fetch takes its identity before then.
  private func start(_ fetch: PageFetch, steps: @escaping @MainActor () async -> Void) {
    unanswered[ObjectIdentifier(fetch)] = fetch
    fetch.task = Task { [weak self] in
      await steps()
      self?.unanswered[ObjectIdentifier(fetch)] = nil
    }
  }

  private func keep(_ body: PageResponseBody) {
    bodies.removeAll { $0.body == nil }
    bodies.append(WeakBody(body: body))
  }

  private struct WeakBody {
    weak var body: PageResponseBody?
  }

  /// Blocks the main thread until the server answers, or `synchronousTimeLimit` passes and the
  /// fetch is cancelled: the fetch runs on a task of its own, off the main actor, which
  /// `Fetcher` never needs.
  public func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    guard let request = requests.request(for: request) else { return nil }
    let responses = responses
    let answer = SynchronousAnswer()
    let task = Task.detached { answer.give(await responses.whole(request)) }
    guard let response = answer.wait(timeout: Self.synchronousTimeLimit) else {
      task.cancel()
      return nil
    }
    return response
  }
}
