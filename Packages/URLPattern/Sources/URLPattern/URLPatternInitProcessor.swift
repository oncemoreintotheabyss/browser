import WebURL

/// Fills in a `URLPattern.Init` from its base URL and, for matching,
/// canonicalizes its components.
/// https://urlpattern.spec.whatwg.org/#canon-processing-for-init
struct URLPatternInitProcessor: Sendable {
  /// The standard's `type`.
  enum Kind: Sendable {
    /// The components are pattern strings, left as they are.
    case pattern
    /// The components are values to match, canonicalized.
    case url
  }

  let kind: Kind
  private let canonicalizer = URLPatternCanonicalizer()
  private let escaper = PatternEscaper()

  init(_ kind: Kind) {
    self.kind = kind
  }

  /// https://urlpattern.spec.whatwg.org/#process-a-urlpatterninit
  ///
  /// `result` holds the standard's starting values of the components.
  func process(
    _ input: URLPattern.Init, into result: URLPattern.Init = URLPattern.Init()
  ) throws(URLPatternError) -> URLPattern.Init {
    var result = result
    var baseURL: WebURL?
    if let baseURLString = input.baseURL {
      guard let url = WebURL(baseURLString) else {
        throw URLPatternError("The base URL \"\(baseURLString)\" is not a valid URL.")
      }
      baseURL = url
      inherit(from: url, by: input, into: &result)
    }
    if let value = input.protocol {
      result.protocol = try processProtocol(value)
    }
    if let value = input.username {
      result.username = kind == .pattern ? value : canonicalizer.canonicalizeUsername(value)
    }
    if let value = input.password {
      result.password = kind == .pattern ? value : canonicalizer.canonicalizePassword(value)
    }
    if let value = input.hostname {
      result.hostname = kind == .pattern ? value : try canonicalizer.canonicalizeHostname(value)
    }
    let resultProtocol = result.protocol ?? ""
    if let value = input.port {
      result.port =
        kind == .pattern
        ? value : try canonicalizer.canonicalizePort(value, protocol: resultProtocol)
    }
    if let value = input.pathname {
      result.pathname = try processPathname(
        resolving(value, against: baseURL), protocol: resultProtocol)
    }
    if let value = input.search {
      let stripped = removingLeading("?", from: value)
      result.search = kind == .pattern ? stripped : canonicalizer.canonicalizeSearch(stripped)
    }
    if let value = input.hash {
      let stripped = removingLeading("#", from: value)
      result.hash = kind == .pattern ? stripped : canonicalizer.canonicalizeHash(stripped)
    }
    return result
  }

  /// Takes from the base URL each component that is less specific than the
  /// components `input` gives.
  private func inherit(
    from baseURL: WebURL, by input: URLPattern.Init, into result: inout URLPattern.Init
  ) {
    let givesProtocol = input.protocol != nil
    let givesHostname = givesProtocol || input.hostname != nil
    let givesPort = givesHostname || input.port != nil
    let givesPathname = givesPort || input.pathname != nil
    let givesSearch = givesPathname || input.search != nil
    let givesHash = givesSearch || input.hash != nil
    let givesUsername = givesPort || input.username != nil
    let givesPassword = givesUsername || input.password != nil
    if !givesProtocol {
      result.protocol = processBaseURLString(baseURL.scheme)
    }
    if kind != .pattern, !givesUsername {
      result.username = processBaseURLString(baseURL.username)
    }
    if kind != .pattern, !givesPassword {
      result.password = processBaseURLString(baseURL.password)
    }
    if !givesHostname {
      result.hostname = processBaseURLString(baseURL.host?.serialized ?? "")
    }
    if !givesPort {
      result.port = baseURL.port.map { String($0) } ?? ""
    }
    if !givesPathname {
      result.pathname = processBaseURLString(baseURL.path.serialized)
    }
    if !givesSearch {
      result.search = processBaseURLString(baseURL.query ?? "")
    }
    if !givesHash {
      result.hash = processBaseURLString(baseURL.fragment ?? "")
    }
  }

  /// A relative pathname joined to the base URL's path, up to and
  /// including its last `/`.
  private func resolving(_ pathname: String, against baseURL: WebURL?) -> String {
    guard let baseURL, !baseURL.hasOpaquePath, !isAbsolutePathname(pathname) else {
      return pathname
    }
    let baseURLPath = processBaseURLString(baseURL.path.serialized).unicodeScalars
    guard let slashIndex = baseURLPath.lastIndex(of: "/") else { return pathname }
    return String(baseURLPath[...slashIndex]) + pathname
  }

  /// https://urlpattern.spec.whatwg.org/#process-a-base-url-string
  private func processBaseURLString(_ input: String) -> String {
    kind == .pattern ? escaper.patternString(input) : input
  }

  /// https://urlpattern.spec.whatwg.org/#is-an-absolute-pathname
  private func isAbsolutePathname(_ input: String) -> Bool {
    let scalars = Array(input.unicodeScalars.prefix(2))
    guard let first = scalars.first else { return false }
    if first == "/" {
      return true
    }
    guard kind == .pattern, scalars.count == 2, scalars[1] == "/" else { return false }
    return first == "\\" || first == "{"
  }

  /// https://urlpattern.spec.whatwg.org/#process-protocol-for-init
  private func processProtocol(_ value: String) throws(URLPatternError) -> String {
    var scalars = value.unicodeScalars
    if scalars.last == ":" {
      scalars.removeLast()
    }
    let stripped = String(scalars)
    return kind == .pattern ? stripped : try canonicalizer.canonicalizeProtocol(stripped)
  }

  /// https://urlpattern.spec.whatwg.org/#process-pathname-for-init
  private func processPathname(
    _ value: String, protocol protocolValue: String
  ) throws(URLPatternError) -> String {
    guard kind == .url else { return value }
    if protocolValue.isEmpty || SpecialScheme(protocolValue) != nil {
      return canonicalizer.canonicalizePathname(value)
    }
    return try canonicalizer.canonicalizeOpaquePathname(value)
  }

  /// `input` without one leading `delimiter`, if it has one.
  private func removingLeading(_ delimiter: Unicode.Scalar, from input: String) -> String {
    let scalars = input.unicodeScalars
    guard scalars.first == delimiter else { return input }
    return String(String.UnicodeScalarView(scalars.dropFirst()))
  }
}
