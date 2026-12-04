import WebURL

/// A canonicalized host name (RFC 6265bis, draft-ietf-httpbis-rfc6265bis-22,
/// 5.1.2), taken from a URL's host.
///
/// The URL parser has already done the draft's canonicalization: a domain
/// is ASCII, lowercase, with IDNA applied, and the parser fails on what
/// IDNA rejects. An IP address is kept as the URL serializes it (an IPv6
/// address in brackets), so cookies work on IP hosts as in other browsers.
/// An empty or opaque host fails to canonicalize.
struct CanonicalHost: Hashable {
  /// The host as cookie domains are compared with it.
  let name: String

  /// Whether the host is an IP address rather than a host name, for
  /// domain matching (5.1.3).
  let isIPAddress: Bool

  init?(_ url: WebURL) {
    switch url.host {
    case .domain(let domain):
      name = domain
      isIPAddress = false
    case .ipv4(let address):
      name = address.serialized
      isIPAddress = true
    case .ipv6(let address):
      name = "[\(address.serialized)]"
      isIPAddress = true
    case .empty, .opaque, nil:
      return nil
    }
  }

  /// Whether this host domain-matches `domain` (5.1.3).
  func domainMatches(_ domain: String) -> Bool {
    DomainMatch.matches(name, domain: domain, stringIsIPAddress: isIPAddress)
  }

  /// The domains a cookie that this host may receive can have: the host
  /// and, for a host name, each domain it is a subdomain of.
  var cookieDomains: [String] {
    guard !isIPAddress else { return [name] }

    let labels = name.split(separator: ".", omittingEmptySubsequences: false)
    return labels.indices.map { labels[$0...].joined(separator: ".") }
  }
}

/// Domain matching (5.1.3).
enum DomainMatch {
  /// Whether `string` domain-matches `domain`. Both are canonicalized.
  static func matches(_ string: String, domain: String, stringIsIPAddress: Bool) -> Bool {
    guard string != domain else { return true }

    return !stringIsIPAddress && !domain.isEmpty && string.hasSuffix("." + domain)
  }

  /// Whether a canonical domain stored on a cookie is an IP address.
  static func isIPAddress(_ domain: String) -> Bool {
    guard let url = WebURL("http://\(domain)/") else { return false }

    return CanonicalHost(url)?.isIPAddress ?? false
  }
}
