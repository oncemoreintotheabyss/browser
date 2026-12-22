/// How far the clock a page reads is from the wall clock: ahead by the time its virtual timers
/// have skipped, and behind by the real time the run spent waiting for the network, which a
/// page does not see pass, as its timers do not (#2159).
@MainActor
final class PageClockOffset {
  private var skipped = 0
  /// Each wait's whole milliseconds, summed: the page reads whole milliseconds, so taking away
  /// the fraction of a wait too could move its clock back further than it saw time pass (#2254).
  private var waited = 0

  /// Told the new offset, in milliseconds, each time it changes.
  var onChange: (@MainActor (Int) -> Void)?

  /// The offset in milliseconds.
  var milliseconds: Int { skipped - waited }

  /// The timers have skipped `milliseconds` since the page started.
  func timersSkipped(to milliseconds: Int) {
    skipped = milliseconds
    onChange?(self.milliseconds)
  }

  /// The run waited `duration` for an answer from the network.
  func waitedForNetwork(_ duration: Duration) {
    waited += Int((duration / .milliseconds(1)).rounded(.down))
    onChange?(milliseconds)
  }
}
