import Infra
import WebURL

/// The URL Pattern Standard's encoding callbacks: each canonicalizes a piece
/// of one URL component the way the URL parser would, or throws. The URL
/// parser runs in WebURL (`URLComponentCanonicalizer`).
/// https://urlpattern.spec.whatwg.org/#canon-encoding-callbacks
struct URLPatternCanonicalizer: Sendable {
  private let parser = URLComponentCanonicalizer()

  /// https://urlpattern.spec.whatwg.org/#canonicalize-a-protocol
  func canonicalizeProtocol(_ value: String) throws(URLPatternError) -> String {
    guard !value.isEmpty else { return value }
    guard let scheme = parser.scheme(value) else {
      throw URLPatternError("\"\(value)\" is not a valid protocol.")
    }
    return scheme
  }

  /// https://urlpattern.spec.whatwg.org/#canonicalize-a-username
  func canonicalizeUsername(_ value: String) -> String {
    guard !value.isEmpty else { return value }
    return parser.username(value)
  }

  /// https://urlpattern.spec.whatwg.org/#canonicalize-a-password
  func canonicalizePassword(_ value: String) -> String {
    guard !value.isEmpty else { return value }
    return parser.password(value)
  }

  /// https://urlpattern.spec.whatwg.org/#canonicalize-a-hostname
  func canonicalizeHostname(_ value: String) throws(URLPatternError) -> String {
    guard !value.isEmpty else { return value }
    guard let hostname = parser.hostname(value) else { throw Self.invalid(value) }
    return hostname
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
    // The scheme lets the parser drop a default port.
    guard let port = parser.port(value, scheme: protocolValue ?? "") else {
      throw Self.invalid(value)
    }
    return port
  }

  /// https://urlpattern.spec.whatwg.org/#canonicalize-a-pathname
  func canonicalizePathname(_ value: String) -> String {
    guard let first = value.unicodeScalars.first else { return value }
    // The parser would add a leading slash, and read `/.` as a dot
    // segment; `/-` keeps it from doing either and is taken off after.
    let hasLeadingSlash = first == "/"
    let result = parser.path(hasLeadingSlash ? value : "/-" + value)
    return hasLeadingSlash ? result : String(result.unicodeScalars.dropFirst(2))
  }

  /// https://urlpattern.spec.whatwg.org/#canonicalize-an-opaque-pathname
  func canonicalizeOpaquePathname(_ value: String) throws(URLPatternError) -> String {
    guard !value.isEmpty else { return value }
    guard let path = parser.opaquePath(value) else { throw Self.invalid(value) }
    return path
  }

  /// https://urlpattern.spec.whatwg.org/#canonicalize-a-search
  func canonicalizeSearch(_ value: String) -> String {
    guard !value.isEmpty else { return value }
    return parser.query(value)
  }

  /// https://urlpattern.spec.whatwg.org/#canonicalize-a-hash
  func canonicalizeHash(_ value: String) -> String {
    guard !value.isEmpty else { return value }
    return parser.fragment(value)
  }

  private static func invalid(_ value: String) -> URLPatternError {
    URLPatternError("\"\(value)\" is not valid in this part of a URL.")
  }
}
