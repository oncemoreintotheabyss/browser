import DocumentLoader
import Synchronization
import WebURL

/// The fixture transport, keeping the address of everything it is asked for, in order.
final class ListingTransport: HTTPTransport {
  private let fetched = Mutex<[String]>([])

  /// How often the file called `name` has been asked for.
  func count(of name: String) -> Int {
    fetched.withLock { $0.count { $0.hasSuffix("/\(name)") } }
  }

  func fetch(_ url: WebURL) async throws -> TransportResponse {
    fetched.withLock { $0.append(url.serialized) }
    return try await FixtureTransport().fetch(url)
  }
}
