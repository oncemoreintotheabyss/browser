import Synchronization

@testable import Fetch

/// A clock that moves only when a test moves it: what sleeps on it wakes once it is moved to
/// its deadline.
final class ManualUptime: Sendable {
  private let now = Mutex(Duration.zero)

  var uptime: Uptime {
    Uptime(
      now: { self.now.withLock { $0 } },
      sleepUntil: { deadline in
        while self.now.withLock({ $0 }) < deadline {
          try Task.checkCancellation()
          await Task.yield()
        }
      })
  }

  func move(to time: Duration) {
    now.withLock { $0 = time }
  }
}
