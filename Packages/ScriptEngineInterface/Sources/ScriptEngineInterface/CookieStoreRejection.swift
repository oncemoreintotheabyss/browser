/// How a `CookieStore` method's promise is rejected.
public enum CookieStoreRejection: Error, Sendable, Hashable {
  /// A "SecurityError" `DOMException`, with its message.
  case securityError(String)
  /// A `TypeError`, with its message.
  case typeError(String)
}
