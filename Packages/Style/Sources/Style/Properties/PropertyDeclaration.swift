import CSSParser

/// One longhand and the value a declaration gives it. A shorthand
/// declaration becomes one of these per longhand.
public struct PropertyDeclaration: Sendable, Hashable {
  public var property: PropertyID
  public var value: DeclaredValue

  public init(property: PropertyID, value: DeclaredValue) {
    self.property = property
    self.value = value
  }
}

/// What a declaration gives a longhand.
public enum DeclaredValue: Sendable, Hashable {
  /// A CSS-wide keyword.
  case cssWide(CSSWideKeyword)
  /// A value that matched the property's grammar.
  case specified(SpecifiedValue)
  /// A value containing `var()`, which can only be parsed once the custom
  /// properties of the element are known: CSS Variables 1, section 3.
  case unparsed(UnparsedValue)
}

/// The CSS-wide keywords of CSS Cascading and Inheritance 5, section 7.3.
public enum CSSWideKeyword: String, Sendable, Hashable, CaseIterable {
  case inherit
  case initial
  case revert
  case revertLayer = "revert-layer"
  case revertRule = "revert-rule"
  case unset

  /// The keyword `value` is, if it is a single identifier naming one.
  init?(_ values: [CSSComponentValue]) {
    var cursor = ValueCursor(values)
    guard let keyword = cursor.consumeKeyword(), cursor.isAtEnd else { return nil }
    self.init(rawValue: keyword)
  }
}

/// A declaration's value with `var()` left in: the property or shorthand
/// it was declared for and its component values. CSS Variables 1, section
/// 3, calls a longhand of such a shorthand a "pending-substitution value".
public struct UnparsedValue: Sendable, Hashable {
  /// The property as declared: a longhand, or the shorthand this longhand
  /// came from.
  public var declaredName: String
  /// Which of the declared property's longhands this is.
  public var longhand: PropertyID
  public var values: [CSSComponentValue]

  public init(declaredName: String, longhand: PropertyID, values: [CSSComponentValue]) {
    self.declaredName = declaredName
    self.longhand = longhand
    self.values = values
  }
}
