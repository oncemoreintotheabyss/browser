/// How far the clock a page reads is from the wall clock: ahead by the time its virtual timers
/// have skipped, and behind by the real time the run spent waiting for the network, which a
/// page does not see pass, as its timers do not (#2159).
@MainActor
final class PageClockOffset {
  private var skipped = 0
  private var waited: Duration = .zero

  /// Told the new offset, in milliseconds, each time it changes.
  var onChange: (@MainActor (Int) -> Void)?

  /// The offset in milliseconds.
  var milliseconds: Int { skipped - Int((waited / .milliseconds(1)).rounded(.down)) }

  /// The timers have skipped `milliseconds` since the page started.
  func timersSkipped(to milliseconds: Int) {
    skipped = milliseconds
    onChange?(self.milliseconds)
  }

  /// The run waited `duration` for an answer from the network.
  func waitedForNetwork(_ duration: Duration) {
    waited += duration
    onChange?(milliseconds)
  }
}
