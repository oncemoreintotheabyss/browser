import Foundation
import WebURL

@testable import DocumentLoader

/// A fake transport that never touches the network. It serves `https://example.test/<name>`
/// from `Tests/Fixtures/Responses/<name>`, with the headers in `<name>.headers` if there is one,
/// in the format web-platform-tests uses. A `Location` header redirects, and the response is
/// the target's, as `URLSession` follows redirects.
struct FixtureTransport: HTTPTransport {
  struct NotFound: Error {}

  static let folder = Ratchet.fixtures.appending(path: "Responses")

  func fetch(_ url: WebURL) async throws -> TransportResponse {
    guard url.host?.serialized == "example.test", case .segments(let segments) = url.path,
      let name = segments.last
    else { throw NotFound() }
    let file = Self.folder.appending(path: name)
    let headers = HeadersFile.headers(for: file)
    if let location = headers["location"]?.first, let target = WebURL(location, base: url) {
      return try await fetch(target)
    }
    guard let body = FileManager.default.contents(atPath: file.path()) else { throw NotFound() }
    let contentType = HeadersFile.contentType(for: file)
    return TransportResponse(url: url, contentType: contentType, body: Array(body))
  }
}
