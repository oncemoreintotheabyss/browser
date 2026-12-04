import os

/// Where the engine logs how long each stage took, for checks in the running
/// app: `log show --predicate 'subsystem == "io.github.oncemoreintotheabyss.SwiftEngine"'`.
enum TimingLog {
  private static let logger = Logger(
    subsystem: "io.github.oncemoreintotheabyss.SwiftEngine", category: "Timing")

  /// Runs `work`, then logs `what` it was and how long it took.
  static func measure<Result, Failure: Error>(
    _ what: String,
    _ work: () throws(Failure) -> Result
  ) throws(Failure) -> Result {
    let start = ContinuousClock.now
    defer { log(what, since: start) }
    return try work()
  }

  /// Logs `what` was done and how long it has taken since `start`.
  static func log(_ what: String, since start: ContinuousClock.Instant) {
    let milliseconds = (ContinuousClock.now - start) / .milliseconds(1)
    logger.notice(
      "\(what, privacy: .public): \(milliseconds, format: .fixed(precision: 1), privacy: .public) ms"
    )
  }
}
