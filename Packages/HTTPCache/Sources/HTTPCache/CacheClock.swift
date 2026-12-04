import Foundation

/// Where the cache tells the time: the system's wall clock, or a fixed one in tests.
public protocol CacheClock: Sendable {
  func now() -> Date
}

/// The system's wall clock.
public struct SystemCacheClock: CacheClock {
  public init() {}

  public func now() -> Date { Date() }
}
