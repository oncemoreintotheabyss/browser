extension WebURL {
  /// A host: a domain, an IP address, an opaque host, or the empty host.
  /// https://url.spec.whatwg.org/#concept-host
  public enum Host: Sendable, Hashable {
    /// An ASCII domain, lowercased and with IDNA applied, for example
    /// `example.com` or `xn--53h.example`.
    case domain(String)

    /// The empty host, as in `file:///path`.
    case empty

    /// An IPv4 address.
    case ipv4(IPv4Address)

    /// An IPv6 address.
    case ipv6(IPv6Address)

    /// The host of a URL whose scheme is not special, kept as written apart
    /// from percent-encoding. Never the empty string; that is `empty`.
    case opaque(String)

    /// The host as it appears in a URL; an IPv6 address is in brackets.
    /// https://url.spec.whatwg.org/#concept-host-serializer
    public var serialized: String {
      switch self {
      case .domain(let domain): domain
      case .empty: ""
      case .ipv4(let address): address.serialized
      case .ipv6(let address): "[\(address.serialized)]"
      case .opaque(let host): host
      }
    }
  }
}
