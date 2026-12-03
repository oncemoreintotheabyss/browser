/// A place where the source text does not match the lexical grammar. Every one is a `SyntaxError`.
public struct JSLexicalError: Error, Sendable, Equatable {
  /// What is wrong.
  public var kind: Kind

  /// Where it is wrong.
  public var position: JSSourcePosition

  public init(kind: Kind, position: JSSourcePosition) {
    self.kind = kind
    self.position = position
  }

  public enum Kind: String, Sendable, CaseIterable {
    /// A numeric literal is immediately followed by an `IdentifierStart` or a `DecimalDigit`.
    case identifierAfterNumericLiteral

    /// A `\` in a string literal starts a malformed `\x` or `\u` escape.
    case invalidEscapeSequence

    /// A `\` in an identifier is not a `\u` escape, or the escaped code point may not appear there.
    case invalidIdentifierEscape

    /// A numeric literal has a radix prefix or an exponent with no digits after it.
    case missingDigits

    /// A `_` in a numeric literal is not between two digits, or is in a literal that allows none.
    case misplacedNumericSeparator

    /// A code point that cannot start any token.
    case unexpectedCharacter

    /// A `/*` comment with no closing `*/`.
    case unterminatedComment

    /// A regular expression literal that reaches a line terminator or the end of the source.
    case unterminatedRegularExpression

    /// A string literal that reaches a line terminator or the end of the source.
    case unterminatedString

    /// A template that reaches the end of the source.
    case unterminatedTemplate
  }
}
