/// A URL as the WHATWG URL Standard defines it: a parsed record of scheme,
/// credentials, host, port, path, query, and fragment.
/// https://url.spec.whatwg.org/#concept-url
///
/// A `WebURL` only comes from the standard's parser, so it is always valid
/// and always normalized: parsing its `serialized` form gives it back.
///
///     let base = WebURL("https://example.com/a/b?q#f")
///     let url = WebURL("../c d", base: base)
///     url?.serialized  // "https://example.com/c%20d"
public struct WebURL: Sendable, Hashable {
  /// The scheme, lowercase and without the colon, for example `https`.
  public internal(set) var scheme: String = ""

  /// The percent-encoded username; empty when there is none.
  public internal(set) var username: String = ""

  /// The percent-encoded password; empty when there is none.
  public internal(set) var password: String = ""

  /// The host, or nil for URLs such as `mailto:someone@example.com`.
  public internal(set) var host: Host?

  /// The port, or nil when none was given or it is the scheme's default.
  public internal(set) var port: UInt16?

  /// The path: a list of segments, or one opaque string.
  public internal(set) var path: Path = .segments([])

  /// The percent-encoded query without the leading `?`; nil when the URL has
  /// no query, and the empty string for a lone `?`.
  public internal(set) var query: String?

  /// The percent-encoded fragment without the leading `#`; nil when the URL
  /// has no fragment, and the empty string for a lone `#`.
  public internal(set) var fragment: String?

  /// A record with every component at the standard's initial value, for the
  /// parser to fill in.
  init() {
  }

  /// Parses `input`, resolving it against `base` when it is a relative
  /// reference. Returns nil when the standard's parser fails.
  ///
  /// `queryEncoding` is the standard's encoding, which HTML passes for a
  /// document in a legacy encoding: it encodes the query of a special URL
  /// other than `ws:` and `wss:`. Without it, the query is UTF-8.
  /// https://url.spec.whatwg.org/#concept-url-parser
  public init?(
    _ input: String,
    base: WebURL? = nil,
    queryEncoding: (any QueryEncoding)? = nil
  ) {
    var parser = URLParser(input: input, base: base, queryEncoding: queryEncoding)
    guard let url = parser.run() else { return nil }
    self = url
  }

  /// Whether the scheme is one of `ftp`, `file`, `http`, `https`, `ws`, `wss`.
  /// https://url.spec.whatwg.org/#is-special
  public var isSpecial: Bool {
    SpecialScheme(scheme) != nil
  }

  /// Whether the username or the password is not empty.
  /// https://url.spec.whatwg.org/#include-credentials
  public var includesCredentials: Bool {
    !username.isEmpty || !password.isEmpty
  }

  /// Whether the path is one opaque string, as in `mailto:` or `data:` URLs.
  /// https://url.spec.whatwg.org/#url-opaque-path
  public var hasOpaquePath: Bool {
    if case .opaque = path { true } else { false }
  }

  /// https://url.spec.whatwg.org/#cannot-have-a-username-password-port
  var cannotHaveUsernamePasswordPort: Bool {
    host == nil || host == .empty || scheme == "file"
  }
}
