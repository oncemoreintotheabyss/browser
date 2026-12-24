import Cookies
import Foundation
import Synchronization

/// A clock the test sets and moves by hand.
final class ManualClock: CookieClock {
  private let time: Mutex<Date>

  init(_ start: Date = Date(timeIntervalSince1970: 1_700_000_000)) {
    time = Mutex(start)
  }

  func now() -> Date {
    time.withLock { $0 }
  }

  func advance(by seconds: TimeInterval) {
    time.withLock { $0 = $0.addingTimeInterval(seconds) }
  }
}
