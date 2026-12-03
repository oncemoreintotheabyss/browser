/// A function of CSS Syntax Level 3, section 5.2 "CSS Parsing Results": a
/// name and the component values between its parentheses.
public struct CSSFunction: Sendable, Hashable {
  /// The name before the `(`, with escapes resolved.
  public var name: String

  /// The component values between the parentheses.
  public var value: [CSSComponentValue]

  /// Where the function is in the text that was parsed, from the start of
  /// its name to its closing `)`, as offsets into that text's UTF-8 view.
  public var sourceRange: Range<Int>

  public init(name: String, value: [CSSComponentValue], sourceRange: Range<Int>) {
    self.name = name
    self.value = value
    self.sourceRange = sourceRange
  }
}
