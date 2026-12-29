/// A cookie store that can also be read and written without suspending, for an API that
/// answers at once: `document.cookie`, whose getter and setter are synchronous, makes a
/// non-HTTP request (`CookieAPI.nonHTTP`) through these.
///
/// Each call runs the same algorithms as the `async` methods, atomically against every other
/// call to the store, whatever thread it comes from. It blocks the caller while another
/// call holds the store, which is brief: no call waits on anything but the table.
public protocol SynchronousCookieStore: CookieStore {
  /// `receive(setCookie:for:)`, without suspending.
  @discardableResult
  func receiveSynchronously(setCookie: String, for request: CookieRequest) throws -> Cookie?

  /// `cookieString(for:)`, without suspending.
  func cookieStringSynchronously(for request: CookieRequest) throws -> String
}
