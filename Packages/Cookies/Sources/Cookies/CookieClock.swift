public import Foundation

/// The source of "the current date and time" for a cookie store, so that
/// expiry can be tested with a clock that is set by hand.
public protocol CookieClock: Sendable {
  func now() -> Date
}

/// The system's wall clock.
public struct SystemCookieClock: CookieClock {
  public init() {}

  public func now() -> Date {
    Date()
  }
}
