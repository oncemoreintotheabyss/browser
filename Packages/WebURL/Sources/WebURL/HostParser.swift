/// The host parser and the opaque-host parser.
/// https://url.spec.whatwg.org/#concept-host-parser
struct HostParser: Sendable {
  /// Parses a host. `isOpaque` is true for URLs whose scheme is not special.
  /// Returns nil on failure.
  func parse(_ input: String, isOpaque: Bool) -> WebURL.Host? {
    // Scalars, not Characters: a combining mark after a bracket must not
    // merge with it.
    let scalars = input.unicodeScalars
    if scalars.first == "[" {
      guard scalars.last == "]", scalars.count >= 2 else { return nil }
      let address = String(String.UnicodeScalarView(scalars.dropFirst().dropLast()))
      return IPv6Parser().parse(address).map(WebURL.Host.ipv6)
    }
    if isOpaque {
      return parseOpaque(input)
    }

    let bytes = PercentDecoder().decode(input)
    // The standard decodes invalid UTF-8 to U+FFFD, which the domain parser
    // then always rejects; failing here is the same outcome.
    guard let domain = String(validating: bytes, as: UTF8.self) else { return nil }
    guard let asciiDomain = DomainParser().parse(domain) else { return nil }

    let ipv4Parser = IPv4Parser()
    if ipv4Parser.endsInANumber(asciiDomain) {
      return ipv4Parser.parse(asciiDomain).map(WebURL.Host.ipv4)
    }
    return .domain(asciiDomain)
  }

  /// https://url.spec.whatwg.org/#concept-opaque-host-parser
  private func parseOpaque(_ input: String) -> WebURL.Host? {
    guard !input.unicodeScalars.contains(where: \.isForbiddenHostCodePoint) else { return nil }
    let host = PercentEncodeSet.c0Control.percentEncode(input)
    return host.isEmpty ? .empty : .opaque(host)
  }
}
