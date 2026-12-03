/// A parse error: a place where the specification says "this is a parse
/// error". Parsing always continues past one; the errors are a record for
/// whoever wants to report them.
public struct CSSParseError: Sendable, Hashable {
  /// What went wrong.
  public var kind: Kind

  /// Where it was noticed, as an offset into the UTF-8 view of the text.
  public var offset: Int

  public init(kind: Kind, offset: Int) {
    self.kind = kind
    self.offset = offset
  }

  public enum Kind: Sendable, Hashable {
    /// The input ended inside a comment.
    case endOfFileInComment
    /// The input ended right after the `\` of an escape.
    case endOfFileInEscape
    /// The input ended inside a string.
    case endOfFileInString
    /// The input ended inside an unquoted `url(`.
    case endOfFileInURL
    /// A `\` followed by a newline, outside of a string.
    case invalidEscape
    /// A qualified rule that ended, at the end of the input or at a `;`,
    /// before its `{}`-block.
    case incompleteQualifiedRule
    /// Blocks and functions nested deeper than the parser follows. The
    /// contents of the one that went too deep are dropped.
    case nestingTooDeep
    /// A string was cut short by a newline.
    case newlineInString
    /// A quote, a `(`, or a non-printable code point in an unquoted `url(`.
    case unexpectedCodePointInURL
    /// A `}` with no `{` before it to match.
    case unexpectedRightCurlyBracket
  }
}
