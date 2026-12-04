import Foundation

/// The source of "now" for an HSTS store, so that expiry can be tested with a clock set by hand.
public protocol HSTSClock: Sendable {
  func now() -> Date
}

/// The system's wall clock.
public struct SystemHSTSClock: HSTSClock {
  public init() {}

  public func now() -> Date {
    Date()
  }
}
