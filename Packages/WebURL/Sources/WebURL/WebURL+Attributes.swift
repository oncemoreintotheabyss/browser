extension WebURL {
  /// The URL the way the standard's `URL` JavaScript interface shows it:
  /// every attribute is a string, with the delimiters the interface adds.
  /// Setting an attribute runs the interface's setter and changes this URL.
  /// https://url.spec.whatwg.org/#url-class
  ///
  ///     var url = WebURL("https://example.com/a")!
  ///     url.attributes.host = "example.org:8080"
  ///     url.attributes.search = "q=1"
  ///     url.serialized  // "https://example.org:8080/a?q=1"
  public var attributes: Attributes {
    get { Attributes(url: self) }
    set { self = newValue.url }
  }

  /// The string attributes of the standard's `URL` interface, named as they
  /// are there.
  ///
  /// A setter never fails loudly, exactly as in the interface: a value the
  /// standard does not accept leaves the URL as it was, or changes only the
  /// part of it that was valid.
  public struct Attributes: Sendable, Hashable {
    /// The URL these attributes describe.
    public internal(set) var url: WebURL

    /// The whole URL, serialized. To change it, parse a new `WebURL`; that
    /// is what the interface's `href` setter does, and it is the only setter
    /// that can fail.
    public var href: String {
      url.serialized
    }

    /// The origin, serialized; `null` for an opaque origin.
    public var origin: String {
      url.origin.serialized
    }

    /// The scheme followed by `:`. The setter accepts the scheme with or
    /// without the colon.
    public var `protocol`: String {
      get { url.scheme + ":" }
      set { parse(newValue + ":", stateOverride: .schemeStart) }
    }

    /// The percent-encoded username.
    public var username: String {
      get { url.username }
      set {
        guard !url.cannotHaveUsernamePasswordPort else { return }
        url.username = PercentEncodeSet.userinfo.percentEncode(newValue)
      }
    }

    /// The percent-encoded password.
    public var password: String {
      get { url.password }
      set {
        guard !url.cannotHaveUsernamePasswordPort else { return }
        url.password = PercentEncodeSet.userinfo.percentEncode(newValue)
      }
    }

    /// The host, followed by `:` and the port when there is a port.
    public var host: String {
      get {
        guard let host = url.host else { return "" }
        guard let port = url.port else { return host.serialized }
        return host.serialized + ":" + String(port)
      }
      set {
        guard !url.hasOpaquePath else { return }
        parse(newValue, stateOverride: .host)
      }
    }

    /// The host without the port.
    public var hostname: String {
      get { url.host?.serialized ?? "" }
      set {
        guard !url.hasOpaquePath else { return }
        parse(newValue, stateOverride: .hostname)
      }
    }

    /// The port in decimal, or the empty string when there is none. Setting
    /// the empty string removes the port.
    public var port: String {
      get { url.port.map { String($0) } ?? "" }
      set {
        guard !url.cannotHaveUsernamePasswordPort else { return }
        if newValue.isEmpty {
          url.port = nil
        } else {
          parse(newValue, stateOverride: .port)
        }
      }
    }

    /// The path, serialized.
    public var pathname: String {
      get { url.path.serialized }
      set {
        guard !url.hasOpaquePath else { return }
        url.path = .segments([])
        parse(newValue, stateOverride: .pathStart)
      }
    }

    /// `?` followed by the query, or the empty string when the query is
    /// missing or empty. The setter accepts the query with or without the
    /// `?`; the empty string removes the query.
    public var search: String {
      get {
        guard let query = url.query, !query.isEmpty else { return "" }
        return "?" + query
      }
      set {
        guard !newValue.isEmpty else {
          url.query = nil
          return
        }
        url.query = ""
        parse(removingLeading("?", from: newValue), stateOverride: .query)
      }
    }

    /// `#` followed by the fragment, or the empty string when the fragment
    /// is missing or empty. The setter accepts the fragment with or without
    /// the `#`; the empty string removes the fragment.
    public var hash: String {
      get {
        guard let fragment = url.fragment, !fragment.isEmpty else { return "" }
        return "#" + fragment
      }
      set {
        guard !newValue.isEmpty else {
          url.fragment = nil
          return
        }
        url.fragment = ""
        parse(removingLeading("#", from: newValue), stateOverride: .fragment)
      }
    }

    /// Runs the basic URL parser on `input` with this URL and a state
    /// override. The parser changes the URL as it goes, so what it did
    /// before a failure stays, as the standard has it.
    private mutating func parse(_ input: String, stateOverride: URLParser.State) {
      var parser = URLParser(input: input, url: url, stateOverride: stateOverride)
      _ = parser.run()
      url = parser.url
    }

    /// `input` without one leading `delimiter`, if it has one.
    private func removingLeading(_ delimiter: Unicode.Scalar, from input: String) -> String {
      let scalars = input.unicodeScalars
      guard scalars.first == delimiter else { return input }
      return String(String.UnicodeScalarView(scalars.dropFirst()))
    }
  }
}
