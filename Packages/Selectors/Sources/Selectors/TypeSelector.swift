/// A type selector (`h1`, `svg|a`) or a universal selector (`*`, `svg|*`):
/// Selectors Level 4, sections 5.1 and 5.2.
public struct TypeSelector: Sendable, Hashable {
  /// The namespace the element has to be in.
  public var namespace: SelectorNamespace

  /// The element's local name, or `nil` for the universal selector.
  public var localName: SelectorName?

  public init(namespace: SelectorNamespace, localName: SelectorName?) {
    self.namespace = namespace
    self.localName = localName
  }

  /// Whether this is the universal selector.
  public var isUniversal: Bool { localName == nil }
}
