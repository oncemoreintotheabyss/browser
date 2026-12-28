import Foundation

@testable import WPTTestharness

/// A wall clock that moves only when a test moves it, so what a page's clock reads does not
/// depend on how long its scripts take to run on a loaded machine (#3700).
@MainActor
final class ManualWallClock: PageWallClock {
  private let start = ContinuousClock.now
  private var elapsed = Duration.zero

  /// 2026-01-01T00:00:00Z.
  static let startMillisecondsSince1970 = 1_767_225_600_000

  var onMove: (@MainActor () -> Void)?

  var now: ContinuousClock.Instant { start + elapsed }

  var millisecondsSince1970: Int {
    Self.startMillisecondsSince1970 + Int(elapsed / .milliseconds(1))
  }

  func move(by duration: Duration) {
    elapsed += duration
    onMove?()
  }
}
