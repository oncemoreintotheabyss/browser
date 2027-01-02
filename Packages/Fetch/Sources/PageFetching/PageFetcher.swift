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

  /// The policies of the document that makes a request, or nil for those of the page's client.
  public typealias PolicyLookup = @MainActor (ResourceRequest) -> DocumentRequestPolicies?

  private let fetcher: Fetcher
  private let client: RequestClient
  private let policies: PolicyLookup
  private let requests: PageRequests
  private let responses: PageResponses
  private let runTask: TaskRunner

  /// The fetches that have no answer yet, and the bodies scripts still hold.
  private var unanswered: [ObjectIdentifier: PageFetch] = [:]
  private var bodies: [WeakBody] = []

  /// How long a synchronous request may block the main thread before it is a network error.
  public static let synchronousTimeLimit = DispatchTimeInterval.seconds(60)

  /// A fetcher for the page whose requests have `client`, which says its URL, origin, and
  /// policies. `policies` is asked as each request is made, as a document's policies change
  /// while it is parsed, and each of a page's frames has its own. `runTask` runs each answer.
  public init(
    fetcher: Fetcher, client: RequestClient,
    policies: @escaping PolicyLookup = { _ in nil },
    retriesBody: @escaping BodyRetry = { _, _ in false },
    runTask: @escaping TaskRunner = { $0() }
  ) {
    self.fetcher = fetcher
    self.client = client
    self.policies = policies
    requests = PageRequests(client: client)
    responses = PageResponses(fetcher: fetcher, retriesBody: retriesBody)
    self.runTask = runTask
  }

  /// Whether `Fetcher` would block a request from the page to `url` as mixed content: a
  /// beacon from an `https` page to an `http` URL, which `sendBeacon()` then does not send.
  public func blocksAsMixedContent(_ url: String) -> Bool {
    guard let parsed = WebURL(url) else { return false }
    return client.mixedContent.shouldBlockRequest(
      currentURL: parsed, destination: .none, isTopLevelNavigation: false)
  }

  /// The request `resource` asks for, from a client with `policies`, when its document has
  /// some of its own.
  private func request(
    for resource: ResourceRequest, under policies: DocumentRequestPolicies?
  ) -> Request? {
    var request = requests.request(for: resource)
    if let policies {
      request?.client?.cspList = policies.cspList
      request?.client?.violationReporter = DocumentViolations(report: policies.report)
    }
    return request
  }

  public func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    guard let request = self.request(for: request, under: policies(request)) else {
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
    guard let request = self.request(for: request, under: policies(request)) else {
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
  /// `Fetcher` never needs. Its violations, which the main actor reports, wait for the answer.
  public func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    let policies = policies(request)
    guard var request = self.request(for: request, under: policies) else { return nil }
    let held = HeldViolations()
    if policies != nil { request.client?.violationReporter = held }
    defer {
      for violation in held.violations { policies?.report(violation) }
    }
    let responses = responses
    let answer = SynchronousAnswer()
    let task = Task.detached { [request] in answer.give(await responses.whole(request)) }
    guard let response = answer.wait(timeout: Self.synchronousTimeLimit) else {
      task.cancel()
      return nil
    }
    return response
  }
}
