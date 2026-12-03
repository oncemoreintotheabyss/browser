/// A token of CSS Syntax Level 3, section 4 "Tokenization".
///
/// Tokens are plain data. A token does not keep the text it was read from;
/// slice the original text with ``sourceRange`` to get it back.
public struct CSSToken: Sendable, Hashable {
  /// What the token is, with the values the specification gives that token type.
  public var kind: Kind

  /// Where the token is in the text the tokenizer was created with, as
  /// offsets into that text's UTF-8 view. The offsets refer to the text
  /// before input preprocessing, so a CR LF pair counts as two.
  public var sourceRange: Range<Int>

  public init(kind: Kind, sourceRange: Range<Int>) {
    self.kind = kind
    self.sourceRange = sourceRange
  }

  /// The token types of CSS Syntax Level 3.
  ///
  /// String values have escapes resolved and input preprocessing applied.
  public enum Kind: Sendable, Hashable {
    /// `<at-keyword-token>`: the name after the `@`.
    case atKeyword(String)
    /// `<bad-string-token>`: a string cut short by a newline.
    case badString
    /// `<bad-url-token>`: an unquoted `url(` that is not a valid URL.
    case badURL
    /// `<CDC-token>`: `-->`.
    case cdc
    /// `<CDO-token>`: `<!--`.
    case cdo
    /// `<colon-token>`.
    case colon
    /// `<comma-token>`.
    case comma
    /// `<delim-token>`: a single code point that is no other token.
    case delimiter(Unicode.Scalar)
    /// `<dimension-token>`: a number followed by a unit.
    case dimension(CSSNumericValue, unit: String)
    /// `<EOF-token>`: the end of the input.
    case endOfFile
    /// `<function-token>`: the name before the `(`.
    case function(String)
    /// `<hash-token>`: the name after the `#`. `isID` is the "id" type flag:
    /// the name is an ident sequence, so the token can be an ID selector.
    case hash(String, isID: Bool)
    /// `<ident-token>`.
    case identifier(String)
    /// `<{-token>`.
    case leftCurlyBracket
    /// `<(-token>`.
    case leftParenthesis
    /// `<[-token>`.
    case leftSquareBracket
    /// `<number-token>`.
    case number(CSSNumericValue)
    /// `<percentage-token>`: the number before the `%`.
    case percentage(CSSNumericValue)
    /// `<}-token>`.
    case rightCurlyBracket
    /// `<)-token>`.
    case rightParenthesis
    /// `<]-token>`.
    case rightSquareBracket
    /// `<semicolon-token>`.
    case semicolon
    /// `<string-token>`: the contents between the quotes.
    case string(String)
    /// `<unicode-range-token>`: an inclusive range of code points. When
    /// `end` is less than `start` the range is empty. Only produced when the
    /// tokenizer is asked to allow unicode ranges.
    case unicodeRange(start: UInt32, end: UInt32)
    /// `<url-token>`: the contents of an unquoted `url(...)`.
    case url(String)
    /// `<whitespace-token>`: one or more whitespace code points.
    case whitespace
  }
}
