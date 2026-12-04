import Foundation

/// The size and age limits RFC 6265bis (draft-ietf-httpbis-rfc6265bis-22)
/// sets for every user agent.
enum CookieLimits {
  /// The most octets a cookie's name and value may have together (5.6, 5.7 step 4).
  static let nameAndValueOctets = 4096

  /// The most octets an attribute value may have (5.6 step 6).
  static let attributeValueOctets = 1024

  /// The longest lifetime `Expires` or `Max-Age` may give: the recommended
  /// 400 days (5.5).
  static let maximumAge: TimeInterval = 34_560_000
}
