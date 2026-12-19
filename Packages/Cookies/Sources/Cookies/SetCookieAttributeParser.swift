import Foundation
import Infra

/// Turns one cookie-av string into an entry of the cookie-attribute-list:
/// steps 4 to 7 of parsing the unparsed-attributes and sections 5.6.1 to
/// 5.6.7 of RFC 6265bis (draft-ietf-httpbis-rfc6265bis-22).
struct SetCookieAttributeParser {
  /// The default-path of the request-uri (5.1.4).
  var defaultPath: [UInt8]

  /// The current time, for `Max-Age` and the lifetime limit (5.5).
  var now: Date

  private var ageLimit: Date {
    now.addingTimeInterval(CookieLimits.maximumAge)
  }

  /// The attribute `cookieAV` appends, or nil when it is ignored.
  func attribute(_ cookieAV: ArraySlice<UInt8>) -> CookieAttribute? {
    let name: [UInt8]
    let value: [UInt8]
    if let (before, after) = cookieAV.split(atFirst: UInt8(ascii: "=")) {
      name = before.trimmingWhitespace
      value = after.trimmingWhitespace
    } else {
      name = cookieAV.trimmingWhitespace
      value = []
    }
    guard value.count <= CookieLimits.attributeValueOctets else { return nil }

    switch name.byteLowercased() {
    case Array("domain".utf8): return domain(value)
    case Array("expires".utf8): return expires(value)
    case Array("httponly".utf8): return .httpOnly
    case Array("max-age".utf8): return maxAge(value)
    case Array("path".utf8): return path(value)
    case Array("samesite".utf8): return sameSite(value)
    case Array("secure".utf8): return .secure
    default: return nil
    }
  }

  /// 5.6.1
  private func expires(_ value: [UInt8]) -> CookieAttribute? {
    guard let expiryTime = CookieDate(parsing: value)?.date else { return nil }

    return .expires(min(expiryTime, ageLimit))
  }

  /// 5.6.2
  private func maxAge(_ value: [UInt8]) -> CookieAttribute? {
    let isNegative = value.first == UInt8(ascii: "-")
    let digits = isNegative ? value.dropFirst() : value[...]
    guard !digits.isEmpty, digits.allSatisfy({ (0x30...0x39).contains($0) }) else { return nil }
    guard !isNegative else { return .maxAge(.distantPast) }

    let limit = Int(CookieLimits.maximumAge)
    var deltaSeconds = 0
    for digit in digits {
      deltaSeconds = min(deltaSeconds * 10 + Int(digit - 0x30), limit)
    }
    guard deltaSeconds > 0 else { return .maxAge(.distantPast) }

    return .maxAge(now.addingTimeInterval(TimeInterval(deltaSeconds)))
  }

  /// 5.6.3
  private func domain(_ value: [UInt8]) -> CookieAttribute {
    let withoutDot = value.first == UInt8(ascii: ".") ? Array(value.dropFirst()) : value
    return .domain(withoutDot.byteLowercased())
  }

  /// 5.6.4
  private func path(_ value: [UInt8]) -> CookieAttribute {
    guard value.first == UInt8(ascii: "/") else { return .path(defaultPath, isExplicit: false) }

    return .path(value)
  }

  /// 5.6.7
  private func sameSite(_ value: [UInt8]) -> CookieAttribute {
    let enforcement = SameSite.allCases.first {
      $0 != .default && value.isByteCaseInsensitiveMatch($0.rawValue.utf8)
    }
    return .sameSite(enforcement ?? .default)
  }
}
