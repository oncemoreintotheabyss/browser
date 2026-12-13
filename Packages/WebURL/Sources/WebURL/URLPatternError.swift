/// Why a URL pattern could not be made or used: the standard's `TypeError`.
/// https://urlpattern.spec.whatwg.org/
public struct URLPatternError: Error, Sendable, Hashable {
  /// What went wrong, for people.
  public var message: String

  init(_ message: String) {
    self.message = message
  }
}
