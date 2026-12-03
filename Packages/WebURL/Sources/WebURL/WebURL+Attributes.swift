extension WebURL {
  /// The URL the way the standard's `URL` JavaScript interface shows it:
  /// every attribute is a string, with the delimiters the interface adds.
  /// https://url.spec.whatwg.org/#url-class
  public var attributes: Attributes {
    Attributes(url: self)
  }

  /// The string attributes of the standard's `URL` interface, named as they
  /// are there.
  public struct Attributes: Sendable, Hashable {
    /// The URL these attributes describe.
    public internal(set) var url: WebURL

    /// The whole URL, serialized.
    public var href: String {
      url.serialized
    }

    /// The origin, serialized; `null` for an opaque origin.
    public var origin: String {
      url.origin.serialized
    }

    /// The scheme followed by `:`.
    public var `protocol`: String {
      url.scheme + ":"
    }

    public var username: String {
      url.username
    }

    public var password: String {
      url.password
    }

    /// The host, followed by `:` and the port when there is a port.
    public var host: String {
      guard let host = url.host else { return "" }
      guard let port = url.port else { return host.serialized }
      return host.serialized + ":" + String(port)
    }

    /// The host without the port.
    public var hostname: String {
      url.host?.serialized ?? ""
    }

    /// The port in decimal, or the empty string when there is none.
    public var port: String {
      url.port.map { String($0) } ?? ""
    }

    /// The path, serialized.
    public var pathname: String {
      url.path.serialized
    }

    /// `?` followed by the query, or the empty string when the query is
    /// missing or empty.
    public var search: String {
      guard let query = url.query, !query.isEmpty else { return "" }
      return "?" + query
    }

    /// `#` followed by the fragment, or the empty string when the fragment
    /// is missing or empty.
    public var hash: String {
      guard let fragment = url.fragment, !fragment.isEmpty else { return "" }
      return "#" + fragment
    }
  }
}
