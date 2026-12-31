/// An observer of a store's changes, told them for as long as this is kept.
public final class CookieChangeObservation: Sendable {
  private let end: @Sendable () -> Void

  /// - Parameter end: stops the observer being told, called once this goes away.
  public init(end: @escaping @Sendable () -> Void) {
    self.end = end
  }

  deinit {
    end()
  }
}
