extension URLPattern {
  /// A URL given as separate components: the standard's `URLPatternInit`.
  /// For a pattern, each component is a pattern string; for matching, it
  /// is the component's value. A component left nil is not given.
  /// https://urlpattern.spec.whatwg.org/#dictdef-urlpatterninit
  public struct Init: Sendable, Hashable {
    public var `protocol`: String?
    public var username: String?
    public var password: String?
    public var hostname: String?
    public var port: String?
    public var pathname: String?
    public var search: String?
    public var hash: String?
    /// A URL that supplies the components that are not given.
    public var baseURL: String?

    public init(
      protocol: String? = nil,
      username: String? = nil,
      password: String? = nil,
      hostname: String? = nil,
      port: String? = nil,
      pathname: String? = nil,
      search: String? = nil,
      hash: String? = nil,
      baseURL: String? = nil
    ) {
      self.protocol = `protocol`
      self.username = username
      self.password = password
      self.hostname = hostname
      self.port = port
      self.pathname = pathname
      self.search = search
      self.hash = hash
      self.baseURL = baseURL
    }
  }

  /// What a pattern is made from, and what it matches: a URL string, or a
  /// URL as separate components. The standard's `URLPatternInput`.
  /// https://urlpattern.spec.whatwg.org/#typedefdef-urlpatterninput
  public enum Input: Sendable, Hashable {
    case components(Init)
    case string(String)
  }

  /// https://urlpattern.spec.whatwg.org/#dictdef-urlpatternoptions
  public struct Options: Sendable, Hashable {
    /// Whether the pathname, search, and hash match without regard to case.
    public var ignoreCase: Bool

    public init(ignoreCase: Bool = false) {
      self.ignoreCase = ignoreCase
    }
  }
}
