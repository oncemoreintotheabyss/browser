import Synchronization

/// Which tree a `DOMTree` is, for a reader that keeps something it computed from one tree and
/// is then handed another: `mutationCount` says only how often its own tree changed, and two
/// trees can have equal counts and equal node IDs.
///
/// A copy of a tree has the original's identity, so a reader is to be given one or the other,
/// not both once they differ.
public struct TreeIdentity: Sendable, Hashable {
  private static let counter = Atomic<UInt64>(0)

  private let value: UInt64

  /// A new identity, unlike any other.
  init() {
    value = Self.counter.add(1, ordering: .relaxed).newValue
  }
}
