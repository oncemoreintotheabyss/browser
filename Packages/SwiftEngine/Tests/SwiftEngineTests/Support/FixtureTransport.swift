import DocumentLoader
import Fetch
import Foundation
import WebURL

/// Serves `Tests/Fixtures/pages/` at `https://example.test/`, so no test
/// touches the network. A file's MIME type comes from its extension; a name
/// with no file behind it fails the way a host that cannot be found does.
/// A name like `report.attachment.html` is served as an attachment named
/// `saved` with the same extension. An HTML file is served as UTF-8, unless it has
/// `.no-charset.` in its name, when its own `<meta charset>` says.
/// A name with `.404.` in it is served with a 404 status. A
/// name starting `via-http-` is served as if redirected through the same
/// path over `http` and back. A name with `.slow.` in it is answered after
/// `slowDelay`. A name with `.hanging.` in it is answered only after
/// `hangingDelay`, longer than any test looks, so a test can see the page
/// while it is still missing however slow the machine is.
struct FixtureTransport: HTTPTransport {
  static let host = "example.test"
  static let slowDelay = Duration.milliseconds(500)
  static let hangingDelay = Duration.seconds(60)

  func fetch(_ url: WebURL) async throws -> TransportResponse {
    if url.path.serialized.contains(".slow.") { try await Task.sleep(for: Self.slowDelay) }
    if url.path.serialized.contains(".hanging.") { try await Task.sleep(for: Self.hangingDelay) }
    guard url.host?.serialized == Self.host, case .segments(let segments) = url.path,
      let name = segments.last,
      let body = FileManager.default.contents(atPath: Fixtures.page(name).path())
    else { throw NetworkError(.cannotFindHost, "\(url.serialized) has no fixture") }
    let fileExtension = name.split(separator: ".").last.map(String.init) ?? ""
    let contentType =
      switch fileExtension {
      case "bin": "application/octet-stream"
      case "css": "text/css"
      case "html":
        name.contains(".no-charset.") ? "text/html" : "text/html; charset=utf-8"
      case "png": "image/png"
      default: "text/plain"
      }
    let disposition =
      name.contains(".attachment.") ? "attachment; filename=\"saved.\(fileExtension)\"" : nil
    return TransportResponse(
      url: url, contentType: contentType, body: Array(body), contentDisposition: disposition,
      status: name.contains(".404.") ? 404 : 200, urlList: Self.urlList(to: url, name: name))
  }

  /// `url` alone, or `url` by way of its `http` twin for a `via-http-` name.
  private static func urlList(to url: WebURL, name: String) -> [WebURL] {
    guard name.hasPrefix("via-http-"), let insecure = WebURL("http://\(host)/\(name)") else {
      return [url]
    }
    return [url, insecure, url]
  }

  /// The address the transport serves a fixture page at.
  static func url(_ name: String) -> WebURL {
    WebURL("https://\(host)/\(name)")!
  }

  /// A fixture page as a loaded document, as if served from `url(name)`.
  static func document(_ name: String) async throws -> LoadedDocument {
    try await DocumentLoader(transport: Self()).load(url(name))
  }
}
