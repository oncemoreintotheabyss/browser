/// An `IdentifierName`, or the part of a `PrivateIdentifier` after its `#`.
public struct JSIdentifierName: Sendable, Hashable {
  /// The name's StringValue: its code points, with every `\u` escape replaced by the code point it denotes.
  public var name: String

  /// The keyword spelled by `name`, if any. Set even when the name was written with escapes; the parser
  /// applies the rule that a keyword must not contain one, using `containsEscape`.
  public var keyword: JSKeyword?

  /// Whether the source spelled any part of the name with a `\u` escape.
  public var containsEscape: Bool

  public init(name: String, containsEscape: Bool = false) {
    self.name = name
    self.keyword = JSKeyword(name: name)
    self.containsEscape = containsEscape
  }
}
