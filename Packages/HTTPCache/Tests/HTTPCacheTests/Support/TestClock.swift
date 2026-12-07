import Foundation
import HTTPCache
import Synchronization

/// A clock that stands still until a test moves it.
final class TestClock: CacheClock {
  private let current: Mutex<Date>

  init(_ start: Date = Date(timeIntervalSince1970: 1_800_000_000)) {
    current = Mutex(start)
  }

  func now() -> Date { current.withLock { $0 } }

  func advance(seconds: Double) {
    current.withLock { $0 += seconds }
  }
}
