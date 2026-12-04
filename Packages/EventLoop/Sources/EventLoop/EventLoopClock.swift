/// Where the event loop reads the time: the standard's "unsafe shared current
/// time" (https://w3c.github.io/hr-time/#dfn-unsafe-shared-current-time), as a
/// duration since an origin the clock chooses.
///
/// It must never go backwards. Times are durations, not floating-point
/// milliseconds, so arithmetic on them is exact and tests are deterministic;
/// they become `DOMHighResTimeStamp`s only when handed to script.
public protocol EventLoopClock {
  var now: Duration { get }
}

/// A clock that moves only when told to, for tests and simulated hosts.
public final class ManualClock: EventLoopClock {
  public private(set) var now: Duration

  public init(now: Duration = .zero) {
    self.now = now
  }

  /// Moves the clock forward by `duration`.
  public func advance(by duration: Duration) {
    precondition(duration >= .zero, "a clock never goes backwards")
    now += duration
  }

  /// Moves the clock forward to `time`; does nothing if it is already there.
  public func advance(to time: Duration) {
    now = max(now, time)
  }
}

/// The real time on a `ContinuousClock`, from the moment it was made.
public struct ContinuousEventLoopClock: EventLoopClock, Sendable {
  private let origin: ContinuousClock.Instant

  public init() {
    origin = .now
  }

  public var now: Duration { origin.duration(to: .now) }

  /// The instant on the `ContinuousClock` that is `time` on this clock.
  public func instant(at time: Duration) -> ContinuousClock.Instant {
    origin.advanced(by: time)
  }
}
