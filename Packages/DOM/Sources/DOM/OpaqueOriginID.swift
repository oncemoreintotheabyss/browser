import Synchronization

/// The identity of an opaque origin. Each one made is different from every
/// other made in this process, and equal only to copies of itself.
///
/// https://html.spec.whatwg.org/multipage/browsers.html#concept-origin-opaque
public struct OpaqueOriginID: Sendable, Hashable {
  private static let counter = Atomic<UInt64>(0)

  let value: UInt64

  /// A new opaque origin's identity, unlike any other.
  public init() {
    value = Self.counter.add(1, ordering: .relaxed).newValue
  }
}
