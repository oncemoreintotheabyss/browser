/// One piece of a URL canonicalized the way the basic URL parser would, by running it with a
/// state override on a dummy URL. This is the URL parser half of the URL Pattern Standard's
/// encoding callbacks, which the `URLPattern` package calls; it stays here because it needs
/// the parser's state overrides. Each method returns nil where the parser fails.
///
/// https://urlpattern.spec.whatwg.org/#canon-encoding-callbacks
public struct URLComponentCanonicalizer: Sendable {
  public init() {}

  /// https://urlpattern.spec.whatwg.org/#create-a-dummy-url
  private var dummyURL: WebURL {
    var parser = URLParser(input: "https://dummy.invalid/", base: nil)
    return parser.run() ?? WebURL()
  }

  /// The scheme `value` is, parsed as the start of `value://dummy.invalid/`.
  public func scheme(_ value: String) -> String? {
    WebURL(value + "://dummy.invalid/")?.scheme
  }

  public func username(_ value: String) -> String {
    var url = dummyURL
    url.attributes.username = value
    return url.username
  }

  public func password(_ value: String) -> String {
    var url = dummyURL
    url.attributes.password = value
    return url.password
  }

  /// The serialized host, parsed from the hostname state.
  public func hostname(_ value: String) -> String? {
    parse(value, into: dummyURL, stateOverride: .hostname).map { $0.host?.serialized ?? "" }
  }

  /// The port, parsed from the port state with `scheme` set first, so the parser drops that
  /// scheme's default port: an empty string then.
  public func port(_ value: String, scheme: String) -> String? {
    var url = dummyURL
    url.scheme = scheme
    return parse(value, into: url, stateOverride: .port).map { $0.port.map { String($0) } ?? "" }
  }

  /// The path parsed from the path start state, into an empty path. A failure keeps what the
  /// parser had built, as the URL Pattern Standard's callback does.
  public func path(_ value: String) -> String {
    var url = dummyURL
    url.path = .segments([])
    var parser = URLParser(input: value, url: url, stateOverride: .pathStart)
    return (parser.run() ?? parser.url).path.serialized
  }

  /// The path parsed from the opaque path state, into an empty opaque path.
  public func opaquePath(_ value: String) -> String? {
    var url = dummyURL
    url.path = .opaque("")
    return parse(value, into: url, stateOverride: .opaquePath)?.path.serialized
  }

  /// The query parsed from the query state, into an empty query.
  public func query(_ value: String) -> String {
    var url = dummyURL
    url.query = ""
    var parser = URLParser(input: value, url: url, stateOverride: .query)
    return (parser.run() ?? parser.url).query ?? ""
  }

  /// The fragment parsed from the fragment state, into an empty fragment.
  public func fragment(_ value: String) -> String {
    var url = dummyURL
    url.fragment = ""
    var parser = URLParser(input: value, url: url, stateOverride: .fragment)
    return (parser.run() ?? parser.url).fragment ?? ""
  }

  /// Runs the basic URL parser on `value` with `url` and a state override.
  private func parse(
    _ value: String, into url: WebURL, stateOverride: URLParser.State
  ) -> WebURL? {
    var parser = URLParser(input: value, url: url, stateOverride: stateOverride)
    return parser.run()
  }
}
