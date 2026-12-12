/// A simple selector that may follow the type selector in a compound
/// selector: the `<subclass-selector>` of the grammar, plus the nesting
/// selector.
public enum SubclassSelector: Sendable, Hashable {
  /// An attribute selector.
  case attribute(AttributeSelector)
  /// `.name`.
  case `class`(String)
  /// `.prefix-*`, a class prefix selector (Selectors Level 5, section
  /// 2.1): a class that starts with the prefix, which ends in a hyphen, and
  /// goes on with a character that is not one.
  case classPrefix(String)
  /// `#name`.
  case id(String)
  /// `&`, the nesting selector of CSS Nesting.
  case nesting
  /// A pseudo-class.
  case pseudoClass(PseudoClass)
}

/// A compound selector: conditions that all hold for one element.
///
/// It follows the grammar: an optional type selector, which can only come
/// first, and then subclass selectors in the order they were written.
public struct CompoundSelector: Sendable, Hashable {
  /// The type or universal selector, when one was written.
  public var typeSelector: TypeSelector?

  /// The simple selectors after the type selector.
  public var subclassSelectors: [SubclassSelector]

  /// The stylesheet's default namespace, when ``typeSelector`` is `nil` and
  /// the element still has to be in that namespace (section 5.3). It is
  /// `nil` when no default namespace is declared, and for the subject of a
  /// selector inside `:is()`, `:where()`, or `:not()`, which a default
  /// namespace does not limit (section 4.2).
  public var implicitNamespace: String?

  public init(
    typeSelector: TypeSelector? = nil,
    subclassSelectors: [SubclassSelector] = [],
    implicitNamespace: String? = nil
  ) {
    self.typeSelector = typeSelector
    self.subclassSelectors = subclassSelectors
    self.implicitNamespace = implicitNamespace
  }
}
