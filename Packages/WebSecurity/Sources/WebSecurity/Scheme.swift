/// Facts about URL schemes from the URL and Fetch standards.
enum Scheme {
  /// "http" or "https". https://fetch.spec.whatwg.org/#http-scheme
  static func isHTTP(_ scheme: String) -> Bool {
    scheme == "http" || scheme == "https"
  }

  /// A special scheme's default port. https://url.spec.whatwg.org/#default-port
  static func defaultPort(_ scheme: String) -> UInt16? {
    switch scheme {
    case "ftp": 21
    case "http", "ws": 80
    case "https", "wss": 443
    default: nil
    }
  }
}
