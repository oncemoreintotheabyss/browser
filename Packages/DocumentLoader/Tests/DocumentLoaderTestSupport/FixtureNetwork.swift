import DocumentLoader
import Fetch
import Foundation
import WebURL

/// A fake HTTP layer for Fetch that never touches the network. It serves
/// `https://example.test/<name>` from `Tests/Fixtures/Responses/<name>`, with the headers in
/// `<name>.headers` if there is one, in the format web-platform-tests uses. A `Location` header
/// makes the response a 302 with no body, which Fetch follows. A `Status` line, which is not a
/// header and is not sent as one, gives the response's status code and message. A `Trickle`
/// line, not sent either, sends that many bytes of the body one at a time before the rest.
public struct FixtureNetwork: HTTPNetwork {
  public struct NotFound: Error {}

  public static let folder = Fixtures.folder.appending(path: "Responses")

  /// The loader's real transport, Fetch, over this network.
  public static let transport = FetchTransport(fetcher: Fetcher(network: FixtureNetwork()))

  public func send(_ request: Request) async throws -> Response {
    let url = request.currentURL
    guard url.host?.serialized == "example.test", case .segments(let segments) = url.path,
      let name = segments.last
    else { throw NotFound() }
    let file = Self.folder.appending(path: name)
    var headers = HeadersFile.headers(for: file)
    let statusLine = headers.removeValue(forKey: "status")?.first ?? "200 OK"
    let trickled = headers.removeValue(forKey: "trickle")?.first.flatMap { Int($0) }
    var headerList = HeaderList()
    for (name, values) in headers {
      for value in values { headerList.append(name: name, value: value) }
    }
    if headerList.contains("Location") {
      return Response(status: 302, statusMessage: "Found", headerList: headerList, body: .bytes([]))
    }
    guard let body = FileManager.default.contents(atPath: file.path()) else { throw NotFound() }
    let (status, statusMessage) = Self.status(from: statusLine)
    return Response(
      status: status, statusMessage: statusMessage, headerList: headerList,
      body: Self.body(Array(body), trickled: trickled))
  }

  /// The bytes at once, or as a stream of the first `trickled` bytes one at a time and then
  /// the rest, as web-platform-tests' `trickle.py` sends them.
  private static func body(_ bytes: [UInt8], trickled: Int?) -> ResponseBody {
    guard let trickled else { return .bytes(bytes) }
    return .stream(
      AsyncThrowingStream { continuation in
        for byte in bytes.prefix(trickled) {
          continuation.yield([byte])
        }
        continuation.yield(Array(bytes.dropFirst(trickled)))
        continuation.finish()
      })
  }

  /// `404 Not Found` as its code and message.
  private static func status(from line: String) -> (Int, String) {
    let parts = line.split(separator: " ", maxSplits: 1)
    let code = parts.first.flatMap { Int($0) } ?? 200
    return (code, parts.count > 1 ? String(parts[1]) : "")
  }
}
