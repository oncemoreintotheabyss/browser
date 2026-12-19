import Foundation
import Infra
import WebURL

/// The Cookie Store API's "set a cookie" up to the storage model: checks a script's
/// `CookieInit` and turns it into the cookie-name, cookie-value, and cookie-attribute-list the
/// storage model (RFC 6265bis, draft-ietf-httpbis-rfc6265bis-22, 5.7) receives.
/// https://cookiestore.spec.whatwg.org/#set-cookie-algorithm
struct ScriptCookieSetting {
  var publicSuffixList: PublicSuffixList

  /// The cookie to receive from `url` at `now`, or nil when "set a cookie" returns failure.
  func setCookie(_ cookie: CookieInit, url: WebURL, now: Date) -> SetCookie? {
    let name = Self.normalized(cookie.name)
    let value = Self.normalized(cookie.value)
    guard isValid(name: name, value: value) else { return nil }

    let encodedName = Array(name.utf8)
    let encodedValue = Array(value.utf8)
    guard encodedName.count + encodedValue.count <= CookieLimits.nameAndValueOctets else {
      return nil
    }

    let lowercasedName = encodedName.byteLowercased()
    let parser = SetCookieAttributeParser(defaultPath: CookiePath.defaultPath(of: url), now: now)
    var attributes: [CookieAttribute] = []
    if let domain = cookie.domain {
      guard let attribute = domainAttribute(domain, name: lowercasedName, url: url) else {
        return nil
      }
      attributes.append(attribute)
    }
    if let expires = cookie.expires {
      guard cookie.maxAge == nil, expires.isFinite else { return nil }
      attributes += expiresAttribute(expires, now: now)
    } else if let maxAge = cookie.maxAge {
      attributes += parser.attribute(Array("Max-Age=\(maxAge)".utf8)[...]).map { [$0] } ?? []
    }
    guard let path = pathAttribute(cookie.path, name: lowercasedName, url: url) else { return nil }

    attributes += [path, .secure, .sameSite(cookie.sameSite)]
    return SetCookie(name: encodedName, value: encodedValue, attributes: attributes)
  }

  /// "Normalize a cookie name or value": spaces and tabs off both ends.
  static func normalized(_ input: String) -> String {
    let isSpaceOrTab = { (character: Character) in character == " " || character == "\t" }
    return String(input.drop(while: isSpaceOrTab).reversed().drop(while: isSpaceOrTab).reversed())
  }

  /// Steps 3 to 6.
  private func isValid(name: String, value: String) -> Bool {
    let isForbidden = { (scalar: Unicode.Scalar) in
      scalar == ";" || scalar == "\u{7F}" || (scalar.value < 0x20 && scalar != "\t")
    }
    guard !name.unicodeScalars.contains(where: isForbidden) else { return false }
    guard !value.unicodeScalars.contains(where: isForbidden) else { return false }
    guard !name.contains("=") else { return false }

    let lowercasedValue = value.utf8.byteLowercased()
    if name.isEmpty {
      guard !value.contains("="), !value.isEmpty else { return false }
      let prefixes = ["__host-", "__host-http-", "__http-", "__secure-"]
      guard !prefixes.contains(where: { lowercasedValue.starts(with: $0.utf8) }) else {
        return false
      }
    }
    let lowercasedName = name.utf8.byteLowercased()
    return !["__host-http-", "__http-"].contains { lowercasedName.starts(with: $0.utf8) }
  }

  /// Step 12.
  private func domainAttribute(_ domain: String, name: [UInt8], url: WebURL) -> CookieAttribute? {
    guard !domain.hasPrefix("."), !name.starts(with: "__host-".utf8) else { return nil }
    guard let host = url.host else { return nil }

    let suffix = RegistrableDomainSuffix(publicSuffixList: publicSuffixList)
    guard suffix.isSuffixOrEqual(domain, of: host) else { return nil }
    guard let parsed = WebURL.Host(parsing: domain) else { return nil }

    let encoded = Array(parsed.serialized.utf8)
    guard encoded.count <= CookieLimits.attributeValueOctets else { return nil }

    return .domain(encoded.byteLowercased())
  }

  /// Step 13: the `Expires` attribute a date-serialized timestamp gives, which is none when no
  /// cookie-date can represent it (before 1601). A cookie-date is to the second.
  private func expiresAttribute(_ milliseconds: Double, now: Date) -> [CookieAttribute] {
    let seconds = (milliseconds / 1000).rounded()
    guard seconds >= Self.earliestCookieDate else { return [] }

    let ageLimit = now.addingTimeInterval(CookieLimits.maximumAge)
    return [.expires(min(Date(timeIntervalSince1970: seconds), ageLimit))]
  }

  /// 1 January 1601, the earliest date a cookie-date parses to (5.1.1).
  private static let earliestCookieDate: TimeInterval = -11_644_473_600

  /// Steps 15 to 19.
  private func pathAttribute(_ path: String, name: [UInt8], url: WebURL) -> CookieAttribute? {
    let encoded = path.isEmpty ? CookiePath.defaultPath(of: url) : Array(path.utf8)
    guard encoded.first == UInt8(ascii: "/") else { return nil }
    guard encoded == [UInt8(ascii: "/")] || !name.starts(with: "__host-".utf8) else { return nil }
    guard encoded.count <= CookieLimits.attributeValueOctets else { return nil }

    return .path(encoded)
  }
}

extension SetCookie {
  /// A cookie already parsed, as the Cookie Store API makes one.
  init(name: [UInt8], value: [UInt8], attributes: [CookieAttribute]) {
    self.name = name
    self.value = value
    self.attributes = attributes
  }
}
