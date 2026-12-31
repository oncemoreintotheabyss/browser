import Foundation
import Synchronization

/// The observers of a store's changes, each told every batch of changes the store makes, in
/// the order it makes them: the streams it hands out from `changes()`, and the functions
/// given to `observeChanges(_:)`.
final class CookieChangeObservers: Sendable {
  private let observers = Mutex<[UUID: @Sendable ([CookieChange]) -> Void]>([:])

  /// A new stream of batches, which stops being told once its consumer goes away.
  func stream() -> AsyncStream<[CookieChange]> {
    let (stream, continuation) = AsyncStream.makeStream(of: [CookieChange].self)
    let id = add { continuation.yield($0) }
    continuation.onTermination = { [weak self] _ in self?.remove(id) }
    return stream
  }

  /// Has `observer` told each batch before `publish(_:)` returns, while the result is kept.
  func observe(_ observer: @escaping @Sendable ([CookieChange]) -> Void)
    -> CookieChangeObservation
  {
    let id = add(observer)
    return CookieChangeObservation { [weak self] in self?.remove(id) }
  }

  /// Tells every observer `changes`, unless there are none.
  func publish(_ changes: [CookieChange]) {
    guard !changes.isEmpty else { return }
    for observer in observers.withLock({ Array($0.values) }) {
      observer(changes)
    }
  }

  private func add(_ observer: @escaping @Sendable ([CookieChange]) -> Void) -> UUID {
    let id = UUID()
    observers.withLock { $0[id] = observer }
    return id
  }

  private func remove(_ id: UUID) {
    observers.withLock { $0[id] = nil }
  }
}
