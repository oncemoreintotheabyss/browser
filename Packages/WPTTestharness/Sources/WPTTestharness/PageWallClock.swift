/// A wall clock a test gives a page's run in place of the real one (#3700): the page's clock
/// reads it, and the run times its waits for the network on it, so what the page's clock
/// reads does not depend on how long its scripts take to run on a loaded machine.
@MainActor
protocol PageWallClock: AnyObject, Sendable {
  /// Now, for timing the run's waits for the network.
  var now: ContinuousClock.Instant { get }

  /// Now, in milliseconds since 1970, which the page's `Date.now()` starts from.
  var millisecondsSince1970: Int { get }

  /// Told each time the clock moves.
  var onMove: (@MainActor () -> Void)? { get set }

  /// Runs `action` once the clock reaches `instant`.
  func run(at instant: ContinuousClock.Instant, _ action: @escaping @MainActor () -> Void)
}
