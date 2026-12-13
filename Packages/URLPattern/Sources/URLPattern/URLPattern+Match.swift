import WebURL

extension URLPattern {
  /// Matches a URL string, which may be relative to `baseURL`, or a URL
  /// given as separate components, which take no `baseURL`. Returns nil
  /// when the input does not match, or is not a valid URL. Throws when
  /// components are given with a `baseURL`.
  /// https://urlpattern.spec.whatwg.org/#dom-urlpattern-exec
  public func exec(
    _ input: Input = .components(Init()), baseURL: String? = nil
  ) throws(URLPatternError) -> Result? {
    switch input {
    case .components(let components):
      guard baseURL == nil else {
        throw URLPatternError("Components to match take their base URL in them.")
      }
      let processor = URLPatternInitProcessor(.url)
      let empty = Init(
        protocol: "", username: "", password: "", hostname: "", port: "", pathname: "",
        search: "", hash: "")
      // Components that are not valid in a URL match nothing.
      guard let values = try? processor.process(components, into: empty) else { return nil }
      return match(ComponentValues(values), inputs: [input])
    case .string(let string):
      var base: WebURL?
      var inputs = [input]
      if let baseURL {
        guard let url = WebURL(baseURL) else { return nil }
        base = url
        inputs.append(.string(baseURL))
      }
      guard let url = WebURL(string, base: base) else { return nil }
      return match(ComponentValues(url), inputs: inputs)
    }
  }

  /// Whether the input matches. Throws as `exec(_:baseURL:)` does.
  /// https://urlpattern.spec.whatwg.org/#dom-urlpattern-test
  public func test(
    _ input: Input = .components(Init()), baseURL: String? = nil
  ) throws(URLPatternError) -> Bool {
    try exec(input, baseURL: baseURL) != nil
  }

  /// Matches a parsed URL, as other standards do.
  /// https://urlpattern.spec.whatwg.org/#url-pattern-match
  public func match(_ url: WebURL) -> Result? {
    match(ComponentValues(url), inputs: [.string(url.serialized)])
  }

  private func match(_ values: ComponentValues, inputs: [Input]) -> Result? {
    guard let protocolResult = protocolComponent.match(values.protocol),
      let usernameResult = usernameComponent.match(values.username),
      let passwordResult = passwordComponent.match(values.password),
      let hostnameResult = hostnameComponent.match(values.hostname),
      let portResult = portComponent.match(values.port),
      let pathnameResult = pathnameComponent.match(values.pathname),
      let searchResult = searchComponent.match(values.search),
      let hashResult = hashComponent.match(values.hash)
    else { return nil }
    return Result(
      inputs: inputs,
      protocol: protocolResult,
      username: usernameResult,
      password: passwordResult,
      hostname: hostnameResult,
      port: portResult,
      pathname: pathnameResult,
      search: searchResult,
      hash: hashResult
    )
  }
}

/// The string value of each component of a URL to match.
private struct ComponentValues {
  var `protocol`: String
  var username: String
  var password: String
  var hostname: String
  var port: String
  var pathname: String
  var search: String
  var hash: String

  init(_ url: WebURL) {
    self.protocol = url.scheme
    username = url.username
    password = url.password
    hostname = url.host?.serialized ?? ""
    port = url.port.map { String($0) } ?? ""
    pathname = url.path.serialized
    search = url.query ?? ""
    hash = url.fragment ?? ""
  }

  init(_ values: URLPattern.Init) {
    self.protocol = values.protocol ?? ""
    username = values.username ?? ""
    password = values.password ?? ""
    hostname = values.hostname ?? ""
    port = values.port ?? ""
    pathname = values.pathname ?? ""
    search = values.search ?? ""
    hash = values.hash ?? ""
  }
}
