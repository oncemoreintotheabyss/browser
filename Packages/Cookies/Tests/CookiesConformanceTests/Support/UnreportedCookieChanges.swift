import Cookies
import Synchronization

/// The batches of changes a store has made, from whichever thread, that a page's run has not
/// asked for yet.
final class UnreportedCookieChanges: Sendable {
  private let batches = Mutex<[[CookieChange]]>([])

  func add(_ batch: [CookieChange]) {
    batches.withLock { $0.append(batch) }
  }

  /// The batches so far, oldest first, which are then no longer kept.
  func take() -> [[CookieChange]] {
    batches.withLock { batches in
      defer { batches = [] }
      return batches
    }
  }
}
