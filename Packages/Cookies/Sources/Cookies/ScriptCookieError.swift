/// How a Cookie Store API method's promise is rejected.
public enum ScriptCookieError: Error, Sendable, Hashable {
  /// A "SecurityError" `DOMException`: the global's origin is opaque.
  case securityError
  /// A `TypeError`, with what was wrong.
  case typeError(String)
}
