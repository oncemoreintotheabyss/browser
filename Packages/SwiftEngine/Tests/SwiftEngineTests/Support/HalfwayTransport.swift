import DocumentLoader
import WebURL

/// A transport that streams the first ten bytes of a fixture page, says
/// the page is twice as long, and then sends nothing more: a download
/// caught halfway.
struct HalfwayTransport: HTTPTransport {
  func fetch(_ url: WebURL) async throws -> TransportResponse {
    try await FixtureTransport().fetch(url)
  }

  func fetchStreaming(_ url: WebURL) async throws -> TransportStream {
    let response = try await fetch(url)
    let firstChunk = Array(response.body.prefix(10))
    return TransportStream(
      url: url,
      contentType: response.contentType,
      contentDisposition: nil,
      expectedLength: 20,
      body: AsyncThrowingStream { continuation in
        continuation.yield(firstChunk)
      })
  }
}
