/// Which of the standard's encoding callbacks a component is compiled with,
/// kept with the component so that what it generates is encoded the same
/// way.
/// https://urlpattern.spec.whatwg.org/#canon-encoding-callbacks
enum URLPatternEncoding: Sendable, Hashable {
  case hash
  case hostname
  case ipv6Hostname
  case opaquePathname
  case password
  case pathname
  case port
  case `protocol`
  case search
  case username

  /// Canonicalizes `value` with this encoding callback, or throws.
  func encode(_ value: String) throws(URLPatternError) -> String {
    let canonicalizer = URLPatternCanonicalizer()
    switch self {
    case .hash: return canonicalizer.canonicalizeHash(value)
    case .hostname: return try canonicalizer.canonicalizeHostname(value)
    case .ipv6Hostname: return try canonicalizer.canonicalizeIPv6Hostname(value)
    case .opaquePathname: return try canonicalizer.canonicalizeOpaquePathname(value)
    case .password: return canonicalizer.canonicalizePassword(value)
    case .pathname: return canonicalizer.canonicalizePathname(value)
    case .port: return try canonicalizer.canonicalizePort(value)
    case .protocol: return try canonicalizer.canonicalizeProtocol(value)
    case .search: return canonicalizer.canonicalizeSearch(value)
    case .username: return canonicalizer.canonicalizeUsername(value)
    }
  }
}
