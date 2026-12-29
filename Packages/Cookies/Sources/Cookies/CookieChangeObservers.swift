import Foundation
import Synchronization

/// The streams a store hands out from `changes()`, each told every batch of changes the
/// store makes, in the order it makes them.
final class CookieChangeObservers: Sendable {
  private let continuations = Mutex<[UUID: AsyncStream<[CookieChange]>.Continuation]>([:])

  /// A new stream of batches, which stops being told once its consumer goes away.
  func stream() -> AsyncStream<[CookieChange]> {
    let (stream, continuation) = AsyncStream.makeStream(of: [CookieChange].self)
    let id = UUID()
    continuation.onTermination = { [weak self] _ in
      self?.continuations.withLock { $0[id] = nil }
    }
    continuations.withLock { $0[id] = continuation }
    return stream
  }

  /// Tells every stream `changes`, unless there are none.
  func publish(_ changes: [CookieChange]) {
    guard !changes.isEmpty else { return }
    continuations.withLock { continuations in
      for continuation in continuations.values {
        continuation.yield(changes)
      }
    }
  }
}
