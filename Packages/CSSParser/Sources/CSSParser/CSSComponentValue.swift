/// A component value of CSS Syntax Level 3, section 5.2 "CSS Parsing
/// Results": a preserved token, a function, or a simple block.
public enum CSSComponentValue: Sendable, Hashable {
  /// A `{}`, `[]`, or `()` block and its contents.
  case block(CSSSimpleBlock)
  /// A function and its arguments.
  case function(CSSFunction)
  /// A preserved token: any token other than a function token and the three
  /// opening brackets, which only ever appear as part of a function or block.
  case token(CSSToken)

  /// Where the component value is in the text that was parsed, as offsets
  /// into that text's UTF-8 view.
  public var sourceRange: Range<Int> {
    switch self {
    case .block(let block): block.sourceRange
    case .function(let function): function.sourceRange
    case .token(let token): token.sourceRange
    }
  }
}
