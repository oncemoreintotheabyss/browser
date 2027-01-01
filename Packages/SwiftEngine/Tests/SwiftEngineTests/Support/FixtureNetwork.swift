import Fetch
import Synchronization

/// The fixture transport's pages as the network under a `Fetcher`, for what only Fetch does:
/// a page's `fetch()`. A request with `.held.` in its name is answered once `release()` is
/// called, and noted when it starts and when it is cancelled.
final class FixtureNetwork: HTTPNetwork {
  private let released = AsyncStream<Void>.makeStream()
  private let counts = Mutex((started: 0, cancelled: 0))

  /// How many requests have been held, and how many of them cancelled.
  var held: (started: Int, cancelled: Int) { counts.withLock { $0 } }

  func release() {
    released.continuation.finish()
  }

  func send(_ request: Request) async throws -> Response {
    if request.currentURL.serialized.contains(".held.") {
      // Not cut short by the request's own cancelling, as a server's answer is not.
      let stream = released.stream
      counts.withLock { $0.started += 1 }
      await withTaskCancellationHandler {
        await Task { for await _ in stream {} }.value
      } onCancel: {
        counts.withLock { $0.cancelled += 1 }
      }
    }
    let page = try await FixtureTransport().fetch(request.currentURL)
    return Response(
      status: page.status, statusMessage: page.status == 200 ? "OK" : "Not Found",
      headerList: [("Content-Type", page.contentType ?? "text/plain")], body: .bytes(page.body))
  }
}
