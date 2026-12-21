/// One declaration of a CSS declaration block, as CSSOM keeps it: a longhand or custom
/// property, its value serialized, and whether it is `!important`.
///
/// https://drafts.csswg.org/cssom/#css-declaration
public struct StyleDeclaration: Equatable, Sendable {
  /// The property's name, such as `margin-left` or `--accent`.
  public var property: String

  /// The value, serialized as `getPropertyValue()` returns it.
  public var value: String

  /// Whether the declaration is `!important`.
  public var isImportant: Bool

  public init(property: String, value: String, isImportant: Bool = false) {
    self.property = property
    self.value = value
    self.isImportant = isImportant
  }
}
