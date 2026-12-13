import Foundation
import WebURL

@testable import Fetch

/// A port of web-platform-tests' `fetch/api/resources/redirect.py` (commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78), the server side of the redirect tests: it answers
/// with `redirect_status` (302 by default) and a `Location` built from `location`, carrying its
/// own query parameters along unless `simple` is given. With `max_count`, once it has been
/// asked more than that many times it answers 200 with the number of redirects as its body.
/// The stash of the original is the request count the network passes in. Every response
/// allows the request's `Origin`, with credentials, or any origin when it has none. A
/// CORS-preflight request gets a 200 allowing `allow_headers`, unless `redirect_preflight`
/// says to redirect it too.
enum WPTRedirect {
  static func response(
    to url: WebURL,
    origin: String?,
    count: Int,
    isPreflight: Bool = false
  ) -> Response {
    let parameters = queryParameters(url.query ?? "")
    let value = { (name: String) in parameters.first { $0.name == name }?.value }
    var headerList: HeaderList = [
      ("Content-Type", "text/plain"), ("Cache-Control", "no-cache"), ("Pragma", "no-cache"),
    ]
    if let origin {
      headerList.append(name: "Access-Control-Allow-Origin", value: origin)
      headerList.append(name: "Access-Control-Allow-Credentials", value: "true")
    } else {
      headerList.append(name: "Access-Control-Allow-Origin", value: "*")
    }
    if isPreflight {
      if let allowHeaders = value("allow_headers") {
        headerList.append(name: "Access-Control-Allow-Headers", value: allowHeaders)
      }
      if value("redirect_preflight") == nil {
        return Response(status: 200, headerList: headerList, body: .bytes([]))
      }
    }
    if let maxCount = value("max_count").flatMap(Int.init), count > maxCount {
      return Response(status: 200, headerList: headerList, body: .bytes(Array("\(count - 1)".utf8)))
    }
    if var location = value("location") {
      let scheme = location.prefix { $0 != ":" }
      let isHTTP = !location.contains(":") || scheme == "http" || scheme == "https"
      if value("simple") == nil, isHTTP {
        location += location.contains("?") ? "&" : "?"
        location += parameters.map { "\(encoded($0.name))=\(encoded($0.value))" }
          .joined(separator: "&")
        location += "&count=\(count)"
      }
      headerList.append(name: "Location", value: location)
    }
    if let policy = value("redirect_referrerpolicy") {
      headerList.append(name: "Referrer-Policy", value: policy)
    }
    let status = value("redirect_status").flatMap(Int.init) ?? 302
    return Response(status: status, headerList: headerList, body: .bytes([]))
  }

  /// A port of `fetch/api/resources/redirect-empty-location.py`: `status` (302 by default)
  /// with an empty `Location`.
  static func emptyLocationResponse(to url: WebURL) -> Response {
    let parameters = queryParameters(url.query ?? "")
    let status = parameters.first { $0.name == "status" }.flatMap { Int($0.value) } ?? 302
    return Response(status: status, headerList: [("Location", "")], body: .bytes([]))
  }

  /// `application/x-www-form-urlencoded` pairs, `+` as space, the last of a repeated name
  /// winning as Python's dictionary does.
  static func queryParameters(_ query: String) -> [(name: String, value: String)] {
    var parameters: [(name: String, value: String)] = []
    for (name, value) in allQueryParameters(query) {
      parameters.removeAll { $0.name == name }
      parameters.append((name, value))
    }
    return parameters
  }

  /// Every pair, repeated names included, in order: what wptserve's `get_list` reads.
  static func allQueryParameters(_ query: String) -> [(name: String, value: String)] {
    query.split(separator: "&").map { pair in
      let parts = pair.split(separator: "=", maxSplits: 1).map(String.init)
      return (decoded(parts[0]), parts.count > 1 ? decoded(parts[1]) : "")
    }
  }

  /// The bytes a percent-encoded value stands for, one scalar per byte, as wptserve reads a
  /// query: bytes, not UTF-8.
  private static func decoded(_ text: String) -> String {
    let bytes = Array(text.replacingOccurrences(of: "+", with: " ").utf8)
    return HTTPByte.isomorphicDecode(PercentDecoding.decode(bytes))
  }

  private static func encoded(_ text: String) -> String {
    text.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? text
  }
}
