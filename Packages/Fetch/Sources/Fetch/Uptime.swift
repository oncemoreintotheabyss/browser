/// The time since some fixed moment, and a way to wait for a later one: a clock passed in, so
/// tests can move it.
struct Uptime: Sendable {
  var now: @Sendable () -> Duration
  /// Returns once `now()` is at least the deadline; throws when its task is cancelled.
  var sleepUntil: @Sendable (_ deadline: Duration) async throws -> Void

  /// The real time since the call.
  static func continuous() -> Uptime {
    let start = ContinuousClock.now
    return Uptime(
      now: { ContinuousClock.now - start },
      sleepUntil: { try await ContinuousClock().sleep(until: start + $0) })
  }
}
