extension WebURL {
  /// The origin of a URL. https://url.spec.whatwg.org/#concept-url-origin
  ///
  /// `Origin` is deliberately not `Equatable`. Every opaque origin is distinct
  /// from every other, including one computed from the same URL, and this
  /// type carries no identity to tell them apart. Code that compares origins
  /// has to give opaque origins an identity of its own first.
  public enum Origin: Sendable {
    /// An opaque origin: an internal value that is only the same as itself.
    case opaque

    /// A tuple origin: scheme, host, and port. The port is nil when it is the
    /// scheme's default.
    case tuple(scheme: String, host: Host, port: UInt16?)

    /// The origin as a string: `null` for an opaque origin, and otherwise the
    /// scheme, `://`, the host, and the port when there is one.
    /// https://html.spec.whatwg.org/multipage/browsers.html#ascii-serialisation-of-an-origin
    public var serialized: String {
      switch self {
      case .opaque:
        return "null"
      case .tuple(let scheme, let host, let port):
        let portSuffix = port.map { ":" + String($0) } ?? ""
        return scheme + "://" + host.serialized + portSuffix
      }
    }
  }

  /// The URL's origin. A `file:` URL has an opaque origin here; the standard
  /// leaves that case to the implementation and recommends opaque when in
  /// doubt. A `blob:` URL takes the origin of the URL in its path, as there is
  /// no blob URL store to ask.
  /// https://url.spec.whatwg.org/#concept-url-origin
  public var origin: Origin {
    switch scheme {
    case "blob":
      guard let pathURL = WebURL(path.serialized) else { return .opaque }
      guard pathURL.scheme == "http" || pathURL.scheme == "https" else { return .opaque }
      return pathURL.origin
    case "ftp", "http", "https", "ws", "wss":
      guard let host else { return .opaque }
      return .tuple(scheme: scheme, host: host, port: port)
    default:
      return .opaque
    }
  }
}
