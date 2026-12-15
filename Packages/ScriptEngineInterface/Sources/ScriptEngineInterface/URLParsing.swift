/// The URL Standard's parser and the `URL` interface's setters, as a realm's classes need
/// them: `URL` reads and changes URLs, and `Request` and `Response.redirect()` resolve URLs
/// against the page's.
///
/// The page supplies it, so that neither this seam nor a script engine depends on a URL
/// implementation.
///
/// https://url.spec.whatwg.org/#concept-url-parser
public protocol URLParsing {
  /// `input` parsed, resolved against `base` when given, or nil when the parser fails.
  func parse(_ input: String, base: String?) -> ParsedURL?

  /// The URL that `href` serializes, with `attribute` set to `value` as the `URL`
  /// interface's setter sets it: unchanged where the setter changes nothing. Nil when `href`
  /// does not parse.
  ///
  /// https://url.spec.whatwg.org/#urlutils-members
  func setting(_ attribute: URLAttribute, to value: String, on href: String) -> ParsedURL?
}

/// The settable attributes of the `URL` interface other than `href`, which is set by parsing.
///
/// https://url.spec.whatwg.org/#url-class
public enum URLAttribute: String, CaseIterable, Sendable {
  case hash
  case host
  case hostname
  case password
  case pathname
  case port
  case `protocol`
  case search
  case username
}

/// A parsed URL, as a realm's classes read it: its serialization, its origin, and the `URL`
/// interface's string attributes.
///
/// https://url.spec.whatwg.org/#url-class
public struct ParsedURL: Equatable, Sendable {
  /// The URL, serialized.
  public var href: String

  /// Its origin, serialized: `null` for an opaque origin.
  public var origin: String

  public var `protocol`: String
  public var username: String
  public var password: String
  public var host: String
  public var hostname: String
  public var port: String
  public var pathname: String
  public var search: String
  public var hash: String

  /// Whether its username or password is not empty.
  ///
  /// https://url.spec.whatwg.org/#include-credentials
  public var includesCredentials: Bool { !username.isEmpty || !password.isEmpty }

  public init(
    href: String,
    origin: String,
    protocol: String = "",
    username: String = "",
    password: String = "",
    host: String = "",
    hostname: String = "",
    port: String = "",
    pathname: String = "",
    search: String = "",
    hash: String = ""
  ) {
    self.href = href
    self.origin = origin
    self.protocol = `protocol`
    self.username = username
    self.password = password
    self.host = host
    self.hostname = hostname
    self.port = port
    self.pathname = pathname
    self.search = search
    self.hash = hash
  }

  /// The value of one of the `URL` interface's settable attributes.
  public subscript(attribute: URLAttribute) -> String {
    switch attribute {
    case .hash: hash
    case .host: host
    case .hostname: hostname
    case .password: password
    case .pathname: pathname
    case .port: port
    case .protocol: `protocol`
    case .search: search
    case .username: username
    }
  }
}
