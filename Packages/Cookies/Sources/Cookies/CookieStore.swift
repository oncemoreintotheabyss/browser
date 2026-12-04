/// A user agent's cookie store, usable from any actor.
///
/// `receive(setCookie:for:)` is what a response's `Set-Cookie` header does,
/// and `cookieString(for:)` is the value of the `Cookie` header for a
/// request. Both run the algorithms of RFC 6265bis
/// (draft-ietf-httpbis-rfc6265bis-22) atomically: concurrent calls never see
/// a half-applied change.
public protocol CookieStore: Sendable {
  /// Parses one `Set-Cookie` field value (5.6) and runs the storage model
  /// (5.7). Returns the cookie as stored, or nil when it was ignored (or
  /// stored already expired, which removes the cookie it replaced).
  ///
  /// - Parameter setCookie: the field value, one code point per byte, as
  ///   `Fetch` carries header values.
  @discardableResult
  func receive(setCookie: String, for request: CookieRequest) async throws -> Cookie?

  /// The cookie-string for `request` (5.8.3): the value of its `Cookie`
  /// header, or the empty string when no cookie applies. Updates the
  /// last-access-time of each cookie in it.
  func cookieString(for request: CookieRequest) async throws -> String

  /// Every cookie in the store that has not expired, in no particular order.
  func cookies() async throws -> [Cookie]

  /// Removes every cookie that is not persistent: "the current session is
  /// over" (5.7). The user agent decides when that is.
  func endSession() async throws

  /// Removes every cookie.
  func removeAll() async throws
}
