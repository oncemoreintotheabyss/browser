/// The URL Pattern Standard's encoding callbacks: each canonicalizes a piece
/// of one URL component the way the URL parser would, or throws.
/// https://urlpattern.spec.whatwg.org/#canon-encoding-callbacks
struct URLPatternCanonicalizer: Sendable {
  /// https://urlpattern.spec.whatwg.org/#create-a-dummy-url
  private var dummyURL: WebURL {
    var parser = URLParser(input: "https://dummy.invalid/", base: nil)
    return parser.run() ?? WebURL()
  }

  /// https://urlpattern.spec.whatwg.org/#canonicalize-a-protocol
  func canonicalizeProtocol(_ value: String) throws(URLPatternError) -> String {
    guard !value.isEmpty else { return value }
    guard let url = WebURL(value + "://dummy.invalid/") else {
      throw URLPatternError("\"\(value)\" is not a valid protocol.")
    }
    return url.scheme
  }

  /// https://urlpattern.spec.whatwg.org/#canonicalize-a-username
  func canonicalizeUsername(_ value: String) -> String {
    guard !value.isEmpty else { return value }
    var url = dummyURL
    url.attributes.username = value
    return url.username
  }

  /// https://urlpattern.spec.whatwg.org/#canonicalize-a-password
  func canonicalizePassword(_ value: String) -> String {
    guard !value.isEmpty else { return value }
    var url = dummyURL
    url.attributes.password = value
    return url.password
  }

  /// https://urlpattern.spec.whatwg.org/#canonicalize-a-hostname
  func canonicalizeHostname(_ value: String) throws(URLPatternError) -> String {
    guard !value.isEmpty else { return value }
    let url = try parse(value, into: dummyURL, stateOverride: .hostname)
    return url.host?.serialized ?? ""
  }

  /// https://urlpattern.spec.whatwg.org/#canonicalize-an-ipv6-hostname
  func canonicalizeIPv6Hostname(_ value: String) throws(URLPatternError) -> String {
    var result = ""
    for scalar in value.unicodeScalars {
      guard scalar.isASCIIHexDigit || scalar == "[" || scalar == "]" || scalar == ":" else {
        throw URLPatternError("\"\(value)\" is not a valid IPv6 hostname.")
      }
      result.unicodeScalars.append(scalar.asciiLowercased)
    }
    return result
  }

  /// https://urlpattern.spec.whatwg.org/#canonicalize-a-port
  func canonicalizePort(
    _ value: String, protocol protocolValue: String? = nil
  ) throws(URLPatternError) -> String {
    guard !value.isEmpty else { return value }
    var url = dummyURL
    // The scheme lets the parser drop a default port.
    url.scheme = protocolValue ?? ""
    url = try parse(value, into: url, stateOverride: .port)
    return url.port.map { String($0) } ?? ""
  }

  /// https://urlpattern.spec.whatwg.org/#canonicalize-a-pathname
  func canonicalizePathname(_ value: String) -> String {
    guard let first = value.unicodeScalars.first else { return value }
    // The parser would add a leading slash, and read `/.` as a dot
    // segment; `/-` keeps it from doing either and is taken off after.
    let hasLeadingSlash = first == "/"
    var url = dummyURL
    url.path = .segments([])
    var parser = URLParser(
      input: hasLeadingSlash ? value : "/-" + value, url: url, stateOverride: .pathStart)
    let result = (parser.run() ?? parser.url).path.serialized
    return hasLeadingSlash ? result : String(result.unicodeScalars.dropFirst(2))
  }

  /// https://urlpattern.spec.whatwg.org/#canonicalize-an-opaque-pathname
  func canonicalizeOpaquePathname(_ value: String) throws(URLPatternError) -> String {
    guard !value.isEmpty else { return value }
    var url = dummyURL
    url.path = .opaque("")
    return try parse(value, into: url, stateOverride: .opaquePath).path.serialized
  }

  /// https://urlpattern.spec.whatwg.org/#canonicalize-a-search
  func canonicalizeSearch(_ value: String) -> String {
    guard !value.isEmpty else { return value }
    var url = dummyURL
    url.query = ""
    var parser = URLParser(input: value, url: url, stateOverride: .query)
    return (parser.run() ?? parser.url).query ?? ""
  }

  /// https://urlpattern.spec.whatwg.org/#canonicalize-a-hash
  func canonicalizeHash(_ value: String) -> String {
    guard !value.isEmpty else { return value }
    var url = dummyURL
    url.fragment = ""
    var parser = URLParser(input: value, url: url, stateOverride: .fragment)
    return (parser.run() ?? parser.url).fragment ?? ""
  }

  /// Runs the basic URL parser on `value` with `url` and a state override.
  private func parse(
    _ value: String, into url: WebURL, stateOverride: URLParser.State
  ) throws(URLPatternError) -> WebURL {
    var parser = URLParser(input: value, url: url, stateOverride: stateOverride)
    guard let result = parser.run() else {
      throw URLPatternError("\"\(value)\" is not valid in this part of a URL.")
    }
    return result
  }
}
