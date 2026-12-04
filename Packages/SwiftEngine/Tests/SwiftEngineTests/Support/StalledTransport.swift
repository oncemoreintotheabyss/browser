import DocumentLoader
import WebURL

/// A transport whose responses never arrive, for stopping a navigation
/// while it is under way.
struct StalledTransport: HTTPTransport {
  func fetch(_ url: WebURL) async throws -> TransportResponse {
    try await Task.sleep(for: .seconds(600))
    throw CancellationError()
  }
}
