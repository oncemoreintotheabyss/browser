import Foundation
import Synchronization

@testable import Fetch

/// A fake `HTTPNetwork` that never touches the network, for tests of what Fetch decides before
/// and after a request goes out. `http(s)://<any host>/<name>` is
/// `Tests/Fixtures/Responses/<name>.asis`, a whole HTTP/1.1 response as bytes (status line,
/// headers, blank line, body: wptserve's `.asis` format), read by the same `HTTP1ResponseParser`
/// the real network uses; a name with no file fails. Every request it is sent is kept, in
/// order, in `requests`.
///
/// It stands in for no server: a test of web-platform-tests' own files or handlers runs against
/// wptserve (`WPTServer.network()`).
final class FixtureNetwork: HTTPNetwork {
  struct NotFound: Error {}

  static let folder = Fixtures.root.appending(path: "Responses")

  private let sent = Mutex<[Request]>([])

  var requests: [Request] { sent.withLock { $0 } }

  func send(_ request: Request) async throws -> Response {
    sent.withLock { $0.append(request) }
    guard case .segments(let segments) = request.currentURL.path, let name = segments.last else {
      throw NotFound()
    }
    let data = try Data(contentsOf: Self.folder.appending(path: name + ".asis"))
    var parser = HTTP1ResponseParser(isHeadRequest: request.method == .head)
    parser.append(data)
    guard let response = try parser.response(isEndOfStream: true) else { throw NotFound() }
    return response
  }
}
