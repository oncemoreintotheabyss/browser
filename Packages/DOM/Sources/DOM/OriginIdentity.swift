import Synchronization

/// Which origin a document has, as the standard's shared origin object: two
/// documents with the same identity have one origin, so a domain set through
/// either is the other's too. Two documents can be same origin and still have
/// different identities.
///
/// https://html.spec.whatwg.org/multipage/browsers.html#concept-origin-domain
struct OriginIdentity: Sendable, Hashable {
  private static let counter = Atomic<UInt64>(0)

  let value: UInt64

  /// A new identity, unlike any other.
  init() {
    value = Self.counter.add(1, ordering: .relaxed).newValue
  }
}
