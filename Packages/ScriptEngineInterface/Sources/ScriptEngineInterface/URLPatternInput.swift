/// What a `URLPattern` is made from or matched against: a string, or a `URLPatternInit`
/// dictionary of components.
///
/// https://urlpattern.spec.whatwg.org/#typedefdef-urlpatterninput
public enum URLPatternInput: Equatable, Sendable {
  case components(URLPatternInit)
  case string(String)
}

/// The `URLPatternInit` dictionary: the members a script gave, nil for those it left out.
///
/// https://urlpattern.spec.whatwg.org/#dictdef-urlpatterninit
public struct URLPatternInit: Equatable, Sendable {
  public var `protocol`: String?
  public var username: String?
  public var password: String?
  public var hostname: String?
  public var port: String?
  public var pathname: String?
  public var search: String?
  public var hash: String?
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
