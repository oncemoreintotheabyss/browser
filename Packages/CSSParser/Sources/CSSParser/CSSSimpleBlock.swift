/// A simple block of CSS Syntax Level 3, section 5.2 "CSS Parsing Results":
/// a pair of brackets and the component values between them.
public struct CSSSimpleBlock: Sendable, Hashable {
  /// The specification's "associated token": which brackets the block has.
  public enum Kind: Sendable, Hashable {
    /// A `{}`-block.
    case curlyBracket
    /// A `()`-block.
    case parenthesis
    /// A `[]`-block.
    case squareBracket
  }

  /// Which brackets the block has.
  public var kind: Kind

  /// The component values between the brackets.
  public var value: [CSSComponentValue]

  /// Where the block is in the text that was parsed, from its opening
  /// bracket to its closing one, as offsets into that text's UTF-8 view.
  public var sourceRange: Range<Int>

  public init(kind: Kind, value: [CSSComponentValue], sourceRange: Range<Int>) {
    self.kind = kind
    self.value = value
    self.sourceRange = sourceRange
  }
}
