/// A cookie's same-site-flag: how it is restricted to same-site requests.
/// RFC 6265bis (draft-ietf-httpbis-rfc6265bis-22) sections 5.6.7 and 5.7 step 17.
public enum SameSite: String, Sendable, Hashable, CaseIterable {
  /// No `SameSite` attribute, or one with an unrecognized value. Enforced as
  /// `lax` when cookies are retrieved (5.8.3).
  case `default` = "Default"
  /// Sent only with same-site requests and safe top-level navigations.
  case lax = "Lax"
  /// Sent with cross-site requests too. Stored only when `Secure`.
  case none = "None"
  /// Sent only with same-site requests.
  case strict = "Strict"
}
