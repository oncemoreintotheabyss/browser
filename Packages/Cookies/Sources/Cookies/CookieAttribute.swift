import Foundation

/// One entry of a cookie-attribute-list, as section 5.6 of RFC 6265bis
/// (draft-ietf-httpbis-rfc6265bis-22) appends it.
enum CookieAttribute: Equatable {
  /// The `Domain` attribute without a leading dot, lowercased (5.6.3).
  case domain([UInt8])
  /// The expiry-time of an `Expires` attribute (5.6.1).
  case expires(Date)
  /// `HttpOnly` (5.6.6).
  case httpOnly
  /// The expiry-time a `Max-Age` attribute gives (5.6.2).
  case maxAge(Date)
  /// The cookie-path of a `Path` attribute, or the default-path (5.6.4); `isExplicit` when the
  /// attribute's value is the path, for the `__Host-` prefix's "has-path"
  /// (draft-ietf-httpbis-layered-cookies).
  case path([UInt8], isExplicit: Bool = true)
  /// The enforcement of a `SameSite` attribute (5.6.7).
  case sameSite(SameSite)
  /// `Secure` (5.6.5).
  case secure
}
