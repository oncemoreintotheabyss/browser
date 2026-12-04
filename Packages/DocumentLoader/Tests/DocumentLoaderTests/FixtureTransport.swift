import Foundation
import WebURL

@testable import DocumentLoader

/// A fake transport that never touches the network. It serves `https://example.test/<name>`
/// from `Tests/Fixtures/Responses/<name>`, with the headers in `<name>.headers` if there is one,
/// in the format web-platform-tests uses: one `Name: value` per line. A `Location` header
/// redirects, and the response is the target's, as `URLSession` follows redirects.
struct FixtureTransport: HTTPTransport {
  struct NotFound: Error {}

  static let folder = Ratchet.fixtures.appending(path: "Responses")

  func fetch(_ url: WebURL) async throws -> TransportResponse {
    guard url.host?.serialized == "example.test", case .segments(let segments) = url.path,
      let name = segments.last
    else { throw NotFound() }
    let headers = Self.headers(of: name)
    if let location = headers["location"]?.first, let target = WebURL(location, base: url) {
      return try await fetch(target)
    }
    guard let body = FileManager.default.contents(atPath: Self.folder.appending(path: name).path())
    else { throw NotFound() }
    let contentType = headers["content-type"]?.joined(separator: ", ")
    return TransportResponse(url: url, contentType: contentType, body: Array(body))
  }

  /// Header values by lowercased name, in order.
  static func headers(of name: String) -> [String: [String]] {
    let url = folder.appending(path: name + ".headers")
    guard let text = try? String(contentsOf: url, encoding: .utf8) else { return [:] }
    var headers: [String: [String]] = [:]
    for line in text.split(separator: "\n") {
      guard let colon = line.firstIndex(of: ":") else { continue }
      let name = line[..<colon].lowercased()
      let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
      headers[name, default: []].append(value)
    }
    return headers
  }
}
