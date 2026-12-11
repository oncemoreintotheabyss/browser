import Synchronization

/// The fonts a resolver has already resolved, by request. A page asks for few distinct fonts,
/// but asks for each once per span and per measurement, and matching faces every time was
/// about a tenth of laying out a large page (#769).
final class ResolvedFontCache: Sendable {
  private let resolved = Mutex<[FontRequest: ResolvedFont?]>([:])

  /// The remembered answer for `request`, or else `resolve`'s, remembered.
  func font(for request: FontRequest, resolve: () -> ResolvedFont?) -> ResolvedFont? {
    if let known = resolved.withLock({ $0[request] }) {
      return known
    }
    let font = resolve()
    resolved.withLock { $0[request] = font }
    return font
  }
}
