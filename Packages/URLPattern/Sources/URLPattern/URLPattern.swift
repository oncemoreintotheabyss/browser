import WebURL

/// A pattern that URLs match or do not, component by component, as the
/// WHATWG URL Pattern Standard defines it.
/// https://urlpattern.spec.whatwg.org/
///
///     let pattern = try URLPattern(.string("https://example.com/books/:id"))
///     let result = try pattern.exec(.string("https://example.com/books/12"))
///     result?.pathname.groups  // [Group(name: "id", value: "12")]
public struct URLPattern: Sendable, Hashable {
  let protocolComponent: URLPatternComponent
  let usernameComponent: URLPatternComponent
  let passwordComponent: URLPatternComponent
  let hostnameComponent: URLPatternComponent
  let portComponent: URLPatternComponent
  let pathnameComponent: URLPatternComponent
  let searchComponent: URLPatternComponent
  let hashComponent: URLPatternComponent

  /// Makes a pattern from a pattern string, which may be relative to
  /// `baseURL`, or from separate component patterns, which take no
  /// `baseURL` (they have a `baseURL` of their own). Throws when the
  /// pattern is not valid.
  /// https://urlpattern.spec.whatwg.org/#url-pattern-create
  public init(
    _ input: Input = .components(Init()),
    baseURL: String? = nil,
    options: Options = Options()
  ) throws(URLPatternError) {
    let patterns = try ComponentPatterns(input, baseURL: baseURL)
    let canonicalizer = URLPatternCanonicalizer()
    protocolComponent = try URLPatternComponent(
      patterns.protocol, options: .default, encodingCallback: canonicalizer.canonicalizeProtocol)
    usernameComponent = try URLPatternComponent(
      patterns.username, options: .default, encodingCallback: canonicalizer.canonicalizeUsername)
    passwordComponent = try URLPatternComponent(
      patterns.password, options: .default, encodingCallback: canonicalizer.canonicalizePassword)
    let isIPv6Address = Self.isIPv6Address(patterns.hostname)
    hostnameComponent = try URLPatternComponent(
      patterns.hostname, options: .hostname,
      encodingCallback: { value throws(URLPatternError) in
        isIPv6Address
          ? try canonicalizer.canonicalizeIPv6Hostname(value)
          : try canonicalizer.canonicalizeHostname(value)
      })
    portComponent = try URLPatternComponent(
      patterns.port, options: .default,
      encodingCallback: { value throws(URLPatternError) in
        try canonicalizer.canonicalizePort(value)
      })
    var compileOptions = PatternOptions.default
    compileOptions.ignoreCase = options.ignoreCase
    if protocolComponent.matchesASpecialScheme {
      var pathCompileOptions = PatternOptions.pathname
      pathCompileOptions.ignoreCase = options.ignoreCase
      pathnameComponent = try URLPatternComponent(
        patterns.pathname, options: pathCompileOptions,
        encodingCallback: canonicalizer.canonicalizePathname)
    } else {
      pathnameComponent = try URLPatternComponent(
        patterns.pathname, options: compileOptions,
        encodingCallback: canonicalizer.canonicalizeOpaquePathname)
    }
    searchComponent = try URLPatternComponent(
      patterns.search, options: compileOptions, encodingCallback: canonicalizer.canonicalizeSearch)
    hashComponent = try URLPatternComponent(
      patterns.hash, options: compileOptions, encodingCallback: canonicalizer.canonicalizeHash)
  }

  /// https://urlpattern.spec.whatwg.org/#hostname-pattern-is-an-ipv6-address
  private static func isIPv6Address(_ input: String) -> Bool {
    let scalars = Array(input.unicodeScalars.prefix(2))
    guard scalars.count == 2 else { return false }
    return scalars[0] == "[" || (scalars[0] == "{" || scalars[0] == "\\") && scalars[1] == "["
  }

  /// The normalized pattern string of each component.
  public var `protocol`: String { protocolComponent.patternString }
  public var username: String { usernameComponent.patternString }
  public var password: String { passwordComponent.patternString }
  public var hostname: String { hostnameComponent.patternString }
  public var port: String { portComponent.patternString }
  public var pathname: String { pathnameComponent.patternString }
  public var search: String { searchComponent.patternString }
  public var hash: String { hashComponent.patternString }

  /// Whether a group in any component has a regular expression of its own.
  /// https://urlpattern.spec.whatwg.org/#url-pattern-has-regexp-groups
  public var hasRegExpGroups: Bool {
    [
      protocolComponent, usernameComponent, passwordComponent, hostnameComponent, portComponent,
      pathnameComponent, searchComponent, hashComponent,
    ].contains(where: \.hasRegExpGroups)
  }
}

/// The pattern string of each component, before compiling: the first steps
/// of the standard's "create".
/// https://urlpattern.spec.whatwg.org/#url-pattern-create
private struct ComponentPatterns {
  var `protocol`: String
  var username: String
  var password: String
  var hostname: String
  var port: String
  var pathname: String
  var search: String
  var hash: String

  init(_ input: URLPattern.Input, baseURL: String?) throws(URLPatternError) {
    var patternInit: URLPattern.Init
    switch input {
    case .string(let string):
      patternInit = try ConstructorStringParser.parse(string)
      guard baseURL != nil || patternInit.protocol != nil else {
        throw URLPatternError("A relative pattern string needs a base URL.")
      }
      patternInit.baseURL = baseURL ?? patternInit.baseURL
    case .components(let components):
      guard baseURL == nil else {
        throw URLPatternError("A pattern given as components takes its base URL in them.")
      }
      patternInit = components
    }
    let processed = try URLPatternInitProcessor(.pattern).process(patternInit)
    self.protocol = processed.protocol ?? "*"
    username = processed.username ?? "*"
    password = processed.password ?? "*"
    hostname = processed.hostname ?? "*"
    port = processed.port ?? "*"
    pathname = processed.pathname ?? "*"
    search = processed.search ?? "*"
    hash = processed.hash ?? "*"
    if let defaultPort = SpecialScheme(self.protocol)?.defaultPort, port == String(defaultPort) {
      port = ""
    }
  }
}
