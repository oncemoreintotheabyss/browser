import Foundation
import Infra
import WebURL

/// RFC 6797's user agent processing model (section 8), written once against `HSTSTable` for
/// every store.
///
/// https://www.rfc-editor.org/rfc/rfc6797.html#section-8
struct HSTSPolicy: Sendable {
  let clock: any HSTSClock
  let preloadList: any HSTSPreloadList

  /// Strict-Transport-Security response header field processing (8.1, 8.1.1): only over a
  /// secure transport, only the first field, never for an IP address. `max-age=0` removes the
  /// host. Returns the entry stored, or nil.
  @discardableResult
  func receive(
    _ fieldValues: [String], for url: WebURL, overSecureTransport: Bool, in table: any HSTSTable
  )
    throws -> HSTSEntry?
  {
    guard overSecureTransport, let first = fieldValues.first,
      let header = StrictTransportSecurity(parsing: first), let host = Self.domainName(url.host)
    else { return nil }
    guard header.maxAge > 0 else {
      try table.remove(host: host)
      return nil
    }

    let expiry = clock.now().addingTimeInterval(TimeInterval(header.maxAge))
    let entry = HSTSEntry(host: host, expiry: expiry, includeSubDomains: header.includeSubDomains)
    try table.store(entry)
    return entry
  }

  /// Is the host a Known HSTS Host (8.2, 8.3 step 5)? A superdomain match that includes
  /// subdomains, or a congruent match, among the unexpired entries or the preload list.
  /// Expired entries met on the way are evicted.
  func isKnownHSTSHost(_ host: WebURL.Host?, in table: any HSTSTable) throws -> Bool {
    guard let name = Self.domainName(host) else { return false }

    for candidate in Self.selfAndSuperdomains(of: name) {
      let isCongruent = candidate == name
      if let preloaded = preloadList.entry(forHost: candidate),
        isCongruent || preloaded.includeSubDomains
      {
        return true
      }
      guard let entry = try table.entry(forHost: candidate) else { continue }
      guard entry.expiry > clock.now() else {
        try table.remove(host: candidate)
        continue
      }

      if isCongruent || entry.includeSubDomains { return true }
    }
    return false
  }

  /// Is the host on the preload list, congruently or under a preloaded host that includes
  /// subdomains: Upgrade Insecure Requests' "preloadable HSTS host".
  func isPreloaded(_ host: WebURL.Host?) -> Bool {
    guard let name = Self.domainName(host) else { return false }

    return Self.selfAndSuperdomains(of: name).contains { candidate in
      guard let entry = preloadList.entry(forHost: candidate) else { return false }

      return candidate == name || entry.includeSubDomains
    }
  }

  /// URI loading and port mapping (8.3) under Fetch's main fetch conditions: an `http` URL
  /// whose host is a domain, not under `localhost`, and a Known HSTS Host becomes `https`. An
  /// explicit port 80 becomes 443 (`WebURL` already drops a default port); other ports stay.
  func upgraded(_ url: WebURL, in table: any HSTSTable) throws -> WebURL {
    guard url.scheme == "http", let name = Self.domainName(url.host),
      name.split(separator: ".").last != "localhost", try isKnownHSTSHost(url.host, in: table)
    else { return url }

    var upgraded = url
    upgraded.attributes.protocol = "https"
    return upgraded
  }

  /// The unexpired entries, evicting the expired ones (8.1.1).
  func entries(in table: any HSTSTable) throws -> [HSTSEntry] {
    var current: [HSTSEntry] = []
    for entry in try table.entries() {
      if entry.expiry > clock.now() {
        current.append(entry)
      } else {
        try table.remove(host: entry.host)
      }
    }
    return current
  }

  /// A domain host's name, ASCII lowercase, without one trailing dot; nil for an IP address,
  /// an opaque host, or none.
  static func domainName(_ host: WebURL.Host?) -> String? {
    guard case .domain(let domain) = host else { return nil }

    let name = domain.asciiLowercased()
    let trimmed = name.hasSuffix(".") ? String(name.dropLast()) : name
    return trimmed.isEmpty ? nil : trimmed
  }

  /// `a.b.example` then `b.example` then `example`.
  static func selfAndSuperdomains(of name: String) -> [String] {
    let labels = name.split(separator: ".", omittingEmptySubsequences: false)
    return labels.indices.map { labels[$0...].joined(separator: ".") }
  }
}
