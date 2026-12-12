import Fetch
import Foundation
import Synchronization

/// web-platform-tests' `fetch/api/request/resources/cache.py` as a fake network under Fetch,
/// for every origin: it answers from its query (`tag` or `date` as the validator, `expires`,
/// `vary`, `cache_control`, `redirect`, `content`), with a 304 when the request's validator
/// matches, and keeps the validator and cache headers of each request, which `querystate`
/// would hand the page. The query is read with `URLComponents`, as `request.GET` decodes it.
final class WPTRequestCacheServer: HTTPNetwork {
  static let recordedNames = ["If-None-Match", "If-Modified-Since", "Pragma", "Cache-Control"]

  private let state = Mutex<[[String: String]]>([])

  /// One entry per request, its recorded headers by name.
  var seen: [[String: String]] { state.withLock { $0 } }

  func send(_ request: Request) async throws -> Response {
    let query = Self.query(of: request)
    var recorded: [String: String] = [:]
    if query["ignore"] == nil {
      for name in Self.recordedNames {
        guard let value = request.headerList.get(name), !value.isEmpty else { continue }
        recorded[name] = value
      }
    }
    state.withLock { $0.append(recorded) }
    let tag = query["tag"].map { "\"\($0)\"" }
    var headerList = HeaderList()
    if let tag {
      headerList.set(name: "ETag", value: tag)
    } else if let date = query["date"] {
      headerList.set(name: "Last-Modified", value: date)
    }
    for (parameter, name) in [
      ("expires", "Expires"), ("vary", "Vary"), ("cache_control", "Cache-Control"),
    ] {
      if let value = query[parameter] { headerList.set(name: name, value: value) }
    }
    headerList.set(name: "Access-Control-Allow-Origin", value: "*")
    if let redirect = query["redirect"] {
      headerList.set(name: "Location", value: redirect)
      return Response(
        status: 302, statusMessage: "Redirect", headerList: headerList, body: .bytes([]))
    }
    let noneMatch = request.headerList.get("If-None-Match")
    let modifiedSince = request.headerList.get("If-Modified-Since")
    if (noneMatch != nil && noneMatch == tag)
      || (modifiedSince != nil && modifiedSince == query["date"])
    {
      return Response(
        status: 304, statusMessage: "Not Modified", headerList: headerList, body: .bytes([]))
    }
    headerList.set(name: "Content-Type", value: "text/plain")
    let content = Array((query["content"] ?? "").utf8)
    return Response(status: 200, statusMessage: "OK", headerList: headerList, body: .bytes(content))
  }

  /// Each query parameter's first value, percent-decoded.
  private static func query(of request: Request) -> [String: String] {
    let items = URLComponents(string: request.currentURL.serialized)?.queryItems ?? []
    var query: [String: String] = [:]
    for item in items where query[item.name] == nil {
      query[item.name] = item.value ?? ""
    }
    return query
  }
}
