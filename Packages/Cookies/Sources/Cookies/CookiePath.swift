import WebURL

/// Paths and path-match (RFC 6265bis, draft-ietf-httpbis-rfc6265bis-22, 5.1.4).
enum CookiePath {
  /// The default-path of a cookie set by a response to `url`: its path up
  /// to, not including, the right-most `/`, or `/`.
  static func defaultPath(of url: WebURL) -> [UInt8] {
    let uriPath = Array(url.path.serialized.utf8)
    guard uriPath.first == UInt8(ascii: "/") else { return [UInt8(ascii: "/")] }
    guard uriPath.count(where: { $0 == UInt8(ascii: "/") }) > 1 else { return [UInt8(ascii: "/")] }

    let lastSlash = uriPath.lastIndex(of: UInt8(ascii: "/")) ?? 0
    return Array(uriPath[..<lastSlash])
  }

  /// The path of `url` as cookie paths are matched against it.
  static func requestPath(of url: WebURL) -> String {
    url.path.serialized
  }

  /// Whether `requestPath` path-matches `cookiePath`.
  static func matches(requestPath: String, cookiePath: String) -> Bool {
    let request = Array(requestPath.unicodeScalars)
    let cookie = Array(cookiePath.unicodeScalars)
    guard request.starts(with: cookie) else { return false }

    return request.count == cookie.count || cookie.last == "/" || request[cookie.count] == "/"
  }
}
