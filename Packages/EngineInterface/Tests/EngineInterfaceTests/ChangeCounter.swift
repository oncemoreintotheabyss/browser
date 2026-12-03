import Synchronization

/// Counts observation callbacks, which may arrive on any thread.
final class ChangeCounter: Sendable {
  private let storage = Mutex(0)

  var count: Int {
    storage.withLock { $0 }
  }

  func increment() {
    storage.withLock { $0 += 1 }
  }
}
