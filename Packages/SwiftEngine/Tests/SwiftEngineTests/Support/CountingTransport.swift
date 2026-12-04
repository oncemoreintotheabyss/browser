import DocumentLoader
import Synchronization
import WebURL

/// The fixture transport, counting what it is asked to fetch, so a test can
/// tell a navigation that fetched from one that did not.
final class CountingTransport: HTTPTransport {
  private let fetches = Mutex(0)

  /// How many fetches have been asked for so far.
  var count: Int {
    fetches.withLock { $0 }
  }

  func fetch(_ url: WebURL) async throws -> TransportResponse {
    fetches.withLock { $0 += 1 }
    return try await FixtureTransport().fetch(url)
  }
}
