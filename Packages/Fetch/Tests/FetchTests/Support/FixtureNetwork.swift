import Foundation
import Synchronization
import WebURL

@testable import Fetch

/// A fake `HTTPNetwork` that never touches the network. `http(s)://fixture.test/<name>` is
/// `Tests/Fixtures/Responses/<name>.asis`, a whole HTTP/1.1 response as bytes (status line,
/// headers, blank line, body: wptserve's `.asis` format), read by `HTTP1ResponseParser`.
/// Paths under `/redirect.py` run `WPTRedirect`, a port of web-platform-tests'
/// `fetch/api/resources/redirect.py`, and under `/redirect-empty-location.py` its port of
/// `redirect-empty-location.py`; `/inspect-headers.py` is `WPTInspectHeaders` and
/// `/preflight.py` `WPTPreflight`, with the network's stash, and
/// `/preflight-unterminated-body.py` `WPTPreflightUnterminatedBody`; `/hello.py` and
/// `cross-origin-resource-policy/resources/redirect.py` are `WPTCrossOriginResourcePolicy`'s,
/// and `/echo-as-json.py` is `WPTEchoAsJSON`. A file's response takes
/// `WPTPipe`'s headers. Every request it is sent is kept, in order, in `requests`.
final class FixtureNetwork: HTTPNetwork {
  struct NotFound: Error {}

  static let folder = Fixtures.root.appending(path: "Responses")

  private let sent = Mutex<[Request]>([])

  /// wptserve's stash, as `preflight.py` uses it.
  let preflightStash = WPTPreflight.Stashes()

  var requests: [Request] { sent.withLock { $0 } }

  func send(_ request: Request) async throws -> Response {
    sent.withLock { $0.append(request) }
    let url = request.currentURL
    guard case .segments(let segments) = url.path, let name = segments.last else {
      throw NotFound()
    }
    let isPreflight = request.method == Method("OPTIONS")
    if url.path.serialized.contains("/cross-origin-resource-policy/resources/redirect.py") {
      return WPTCrossOriginResourcePolicy.redirect(to: request)
    }
    switch name {
    case "bad-br-body.py": return WPTBadContentEncoding.response(coding: "br")
    case "bad-gzip-body.py": return WPTBadContentEncoding.response(coding: "gzip")
    case "bad-zstd-body.py": return WPTBadContentEncoding.response(coding: "zstd")
    case "content-type.py": return try WPTContentType.response(to: request)
    case "echo-as-json.py": return WPTEchoAsJSON.response(to: request)
    case "hello.py": return WPTCrossOriginResourcePolicy.hello(to: request)
    case "inspect-headers.py": return WPTInspectHeaders.response(to: request)
    case "nosniff.py": return try WPTNosniff.response(to: request)
    case "parse-headers.py": return try WPTParseHeaders.response(to: request)
    case "preflight.py": return WPTPreflight.response(to: request, stash: preflightStash)
    case "preflight-unterminated-body.py": return WPTPreflightUnterminatedBody.response(to: request)
    case "redirect-empty-location.py": return WPTRedirect.emptyLocationResponse(to: url)
    case "redirect.py":
      let count = requests.count {
        $0.currentURL.path.serialized.hasSuffix("/redirect.py") && $0.method != Method("OPTIONS")
      }
      return WPTRedirect.response(
        to: url, origin: request.headerList.get("Origin"), count: count, isPreflight: isPreflight)
    case "status.py": return WPTStatus.response(to: request)
    default:
      var response = try fileResponse(name: name, for: request)
      WPTPipe.apply(url.query ?? "", to: &response)
      return response
    }
  }

  /// `Tests/Fixtures/Responses/<name>.asis`, read by `HTTP1ResponseParser`. With no such file,
  /// a `web-platform.test` host serves the suite's file at the URL's path, as wptserve does
  /// (`WPTStaticFile`), or a 404; `fixture.test` fails.
  private func fileResponse(name: String, for request: Request) throws -> Response {
    let file = Self.folder.appending(path: name + ".asis")
    guard let data = FileManager.default.contents(atPath: file.path(percentEncoded: false)) else {
      let host = request.currentURL.host?.serialized ?? ""
      guard host.hasSuffix("web-platform.test") else { throw NotFound() }
      let url = request.currentURL
      let status = WPTPipe.status(in: url.query ?? "") ?? 200
      let isHeadRequest = request.method == .head
      return try WPTStaticFile.response(
        path: url.path.serialized, status: status, isHeadRequest: isHeadRequest)
        ?? Response(status: 404, statusMessage: "Not Found", body: .bytes([]))
    }
    // The same HTTP/1.1 parser the real network uses reads the file.
    var parser = HTTP1ResponseParser(isHeadRequest: request.method == .head)
    parser.append(data)
    guard let response = try parser.response(isEndOfStream: true) else { throw NotFound() }
    return response
  }
}
