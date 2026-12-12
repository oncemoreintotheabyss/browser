import Fetch
import Foundation
import Synchronization

@testable import HTTPCache

/// web-platform-tests' `fetch/http-cache/resources/http-cache.py`, its `dispatch=test` half,
/// as a fake network under Fetch: the server answers its nth request with the nth request's
/// data, dates from the test clock, and keeps what it saw, which `dispatch=state` would hand
/// the page. The page sends the data along in a `Test-Requests` header; this port is given it
/// instead.
final class WPTHTTPCacheServer: HTTPNetwork {
  /// One `server_state` entry.
  struct Seen: Sendable {
    var method: String
    var headerList: HeaderList
    /// The response header fields the server noted, lowercased.
    var notedHeaders: [String: String]
  }

  static let notedNames: Set<String> = [
    "content-type", "access-control-allow-origin", "last-modified", "etag",
  ]
  static let locationNames: Set<String> = ["location", "content-location"]
  static let dateNames: Set<String> = ["date", "expires", "last-modified"]

  let uuid: String
  let requests: [CacheTestRequest]
  let clock: TestClock
  private let state = Mutex<[Seen]>([])

  init(uuid: String, requests: [CacheTestRequest], clock: TestClock) {
    self.uuid = uuid
    self.requests = requests
    self.clock = clock
  }

  var seen: [Seen] { state.withLock { $0 } }

  func send(_ request: Request) async throws -> Response {
    let index = state.withLock { $0.count }
    guard requests.indices.contains(index) else {
      return Response(status: 500, statusMessage: "Internal Server Error")
    }
    let config = requests[index]
    var headerList = HeaderList()
    headerList.set(name: "Access-Control-Allow-Credentials", value: "true")
    let noted = addResponseHeaders(config, to: &headerList, url: request.currentURL.serialized)
    let seen = Seen(
      method: request.method.rawValue, headerList: request.headerList, notedHeaders: noted)
    let count = state.withLock { state in
      state.append(seen)
      return state.count
    }
    if noted["access-control-allow-origin"] == nil {
      headerList.set(name: "Access-Control-Allow-Origin", value: "*")
    }
    if noted["content-type"] == nil { headerList.set(name: "Content-Type", value: "text/plain") }
    headerList.set(name: "Server-Request-Count", value: String(count))
    let status = self.status(config, request: request)
    let hasBody = status.code != 204 && status.code != 304
    let content = config.has("response_body") ? (config["response_body"]?.string ?? "") : uuid
    return Response(
      status: status.code, statusMessage: status.message, headerList: headerList,
      body: .bytes(hasBody ? Array(content.utf8) : []))
  }

  /// Sets `response_headers`, a location made the request's URL with a `target` and a number
  /// in a date field made a date that many seconds from now, and returns the noted ones.
  private func addResponseHeaders(
    _ config: CacheTestRequest, to headerList: inout HeaderList, url: String
  )
    -> [String: String]
  {
    var noted: [String: String] = [:]
    for header in config.headers("response_headers") {
      guard let name = header.first?.string else { continue }
      let lowercased = name.lowercased()
      let value = header.count > 1 ? header[1] : .null
      var text = value.text
      if Self.locationNames.contains(lowercased) {
        text = text.isEmpty ? url : "\(url)&target=\(text)"
      }
      if Self.dateNames.contains(lowercased), let delta = value.int {
        text = HTTPDate.format(clock.now().addingTimeInterval(Double(delta)))
      }
      headerList.set(name: name, value: text)
      if Self.notedNames.contains(lowercased) { noted[lowercased] = text }
    }
    return noted
  }

  /// `response_status`, or 200; for a request expected to be validated, 304 when it carries
  /// the validator the first response was noted with, else 999.
  private func status(_ config: CacheTestRequest, request: Request) -> (code: Int, message: String)
  {
    let given = config["response_status"]?.array ?? []
    var status = (code: given.first?.int ?? 200, message: given.dropFirst().first?.text ?? "OK")
    guard config["expected_type"]?.string?.hasSuffix("validated") == true else { return status }
    let reference = seen.first?.notedHeaders ?? [:]
    if let lastModified = reference["last-modified"],
      request.headerList.get("If-Modified-Since") == lastModified
    {
      status = (304, "Not Modified")
    }
    if let etag = reference["etag"], request.headerList.get("If-None-Match") == etag {
      status = (304, "Not Modified")
    }
    return status.code == 304 ? status : (999, "304 Not Generated")
  }
}
