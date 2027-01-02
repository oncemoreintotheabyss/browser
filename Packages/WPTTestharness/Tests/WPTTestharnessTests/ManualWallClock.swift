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

  /// Told each time a run starts to wait, with how long for, so that a test can answer the
  /// wait or move the clock on.
  var onWait: (@MainActor (Duration) -> Void)?

  private var waits: [(instant: ContinuousClock.Instant, action: @MainActor () -> Void)] = []

  var now: ContinuousClock.Instant { start + elapsed }

  var millisecondsSince1970: Int {
    Self.startMillisecondsSince1970 + Int(elapsed / .milliseconds(1))
  }

  func move(by duration: Duration) {
    elapsed += duration
    onMove?()
    let over = waits.filter { $0.instant <= now }
    waits.removeAll { $0.instant <= now }
    for wait in over { wait.action() }
  }

  func run(at instant: ContinuousClock.Instant, _ action: @escaping @MainActor () -> Void) {
    waits.append((instant: instant, action: action))
    onWait?(instant - now)
  }
}
