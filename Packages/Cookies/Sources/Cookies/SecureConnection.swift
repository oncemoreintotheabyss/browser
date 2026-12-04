import WebURL

/// Whether a URL denotes a "secure" connection, which RFC 6265bis
/// (draft-ietf-httpbis-rfc6265bis-22) leaves to the user agent (5.7 step
/// 13, 5.8.3).
///
/// Secure here means a scheme that runs over TLS (`https`, `wss`) or a
/// loopback host (`localhost` and its subdomains, `127.0.0.0/8`, `[::1]`),
/// the hosts Secure Contexts calls potentially trustworthy and that the
/// draft's note names ("localhost" as a trusted host).
enum SecureConnection {
  static func isSecure(_ url: WebURL) -> Bool {
    if url.scheme == "https" || url.scheme == "wss" {
      return true
    }
    switch url.host {
    case .domain(let domain):
      return domain == "localhost" || domain.hasSuffix(".localhost")
    case .ipv4(let address):
      return address.value >> 24 == 127
    case .ipv6(let address):
      return address.serialized == "::1"
    case .empty, .opaque, nil:
      return false
    }
  }
}
