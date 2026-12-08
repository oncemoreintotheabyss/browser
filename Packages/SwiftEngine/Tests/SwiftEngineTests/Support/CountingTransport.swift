import DocumentLoader
import Synchronization
import WebURL

/// The fixture transport, counting the pages it is asked to fetch, so a
/// test can tell a navigation that fetched from one that did not. Icon
/// fetches, which follow every shown document, are not counted.
final class CountingTransport: HTTPTransport {
  private let fetches = Mutex(0)

  /// How many pages have been asked for so far.
  var count: Int {
    fetches.withLock { $0 }
  }

  func fetch(_ url: WebURL) async throws -> TransportResponse {
    if url.serialized.hasSuffix(".html") || url.serialized.contains(".html#") {
      fetches.withLock { $0 += 1 }
    }
    return try await FixtureTransport().fetch(url)
  }
}
