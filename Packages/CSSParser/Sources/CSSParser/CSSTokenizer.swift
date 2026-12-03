/// The tokenizer of CSS Syntax Level 3, section 4 "Tokenization".
///
/// Create one with the text of a stylesheet, already decoded, and call
/// ``nextToken(unicodeRangesAllowed:)`` until it returns an end-of-file token.
/// The tokenizer is a value: copy it to remember a place in the input, and
/// assign the copy back to return there.
public struct CSSTokenizer: Sendable {
  var input: CSSInputStream

  /// The parse errors met so far, in the order they were met.
  public private(set) var parseErrors: [CSSParseError] = []

  /// Creates a tokenizer at the start of `text`.
  public init(_ text: String) {
    input = CSSInputStream(text)
  }

  /// Records a parse error at the next input code point.
  mutating func recordParseError(_ kind: CSSParseError.Kind) {
    recordParseError(kind, at: input.offset)
  }

  /// Records a parse error at `offset`.
  mutating func recordParseError(_ kind: CSSParseError.Kind, at offset: Int) {
    parseErrors.append(CSSParseError(kind: kind, offset: offset))
  }

  /// Moves to `offset`, which must be where a token starts.
  mutating func seek(to offset: Int) {
    input.offset = offset
  }

  /// The original text between two offsets.
  func sourceText(in range: Range<Int>) -> String {
    input.text(in: range)
  }

  /// "Consume a token" (section 4.3.1).
  ///
  /// Comments before the token are skipped and are not part of its source
  /// range. At the end of the input every call returns an end-of-file token.
  ///
  /// - Parameter unicodeRangesAllowed: The specification's "unicode ranges
  ///   allowed" flag. When `true`, text such as `U+26` or `u+4??` is a
  ///   unicode-range token instead of an identifier followed by a number.
  ///   Only the value of the `unicode-range` descriptor is tokenized this way.
  public mutating func nextToken(unicodeRangesAllowed: Bool = false) -> CSSToken {
    consumeComments()
    let start = input.offset
    let kind =
      if unicodeRangesAllowed && nextWouldStartUnicodeRange {
        consumeUnicodeRangeToken()
      } else {
        consumeTokenKind()
      }
    return CSSToken(kind: kind, sourceRange: start..<input.offset)
  }

  /// Every token from here to the end of the input, without the end-of-file
  /// token.
  public mutating func remainingTokens() -> [CSSToken] {
    var tokens: [CSSToken] = []
    while true {
      let token = nextToken()
      if token.kind == .endOfFile { return tokens }
      tokens.append(token)
    }
  }

  private mutating func consumeTokenKind() -> CSSToken.Kind {
    guard let scalar = input.peek() else { return .endOfFile }
    if scalar.isWhitespace {
      consumeWhitespace()
      return .whitespace
    }
    if scalar.isIdentStart {
      return consumeIdentLikeToken()
    }
    if scalar.isDigit {
      return consumeNumericToken()
    }
    if let kind = Self.punctuation(scalar) {
      input.consume()
      return kind
    }
    return consumeOtherKind(startingWith: scalar)
  }

  /// The tokens that are always exactly one code point.
  private static func punctuation(_ scalar: Unicode.Scalar) -> CSSToken.Kind? {
    switch scalar {
    case "(": .leftParenthesis
    case ")": .rightParenthesis
    case ",": .comma
    case ":": .colon
    case ";": .semicolon
    case "[": .leftSquareBracket
    case "]": .rightSquareBracket
    case "{": .leftCurlyBracket
    case "}": .rightCurlyBracket
    default: nil
    }
  }

  private mutating func consumeOtherKind(startingWith scalar: Unicode.Scalar) -> CSSToken.Kind {
    switch scalar {
    case "\"", "'": return consumeStringToken()
    case "#": return consumeTokenKindStartingWithNumberSign()
    case "+", ".": return consumeNumericTokenOrDelimiter(scalar)
    case "-": return consumeTokenKindStartingWithHyphenMinus()
    case "<": return consumeTokenKindStartingWithLessThanSign()
    case "@": return consumeTokenKindStartingWithCommercialAt()
    case "\\": return consumeTokenKindStartingWithReverseSolidus()
    default:
      input.consume()
      return .delimiter(scalar)
    }
  }

  private mutating func consumeTokenKindStartingWithHyphenMinus() -> CSSToken.Kind {
    let second = input.peekSecond()
    let third = input.peekThird()
    if Self.wouldStartNumber("-", second, third) {
      return consumeNumericToken()
    }
    if second == "-", third == ">" {
      input.consume()
      input.consume()
      input.consume()
      return .cdc
    }
    if Self.wouldStartIdentSequence("-", second, third) {
      return consumeIdentLikeToken()
    }
    input.consume()
    return .delimiter("-")
  }

  private mutating func consumeTokenKindStartingWithLessThanSign() -> CSSToken.Kind {
    input.consume()
    if input.peek() == "!", input.peekSecond() == "-", input.peekThird() == "-" {
      input.consume()
      input.consume()
      input.consume()
      return .cdo
    }
    return .delimiter("<")
  }

  /// "Consume as much whitespace as possible."
  mutating func consumeWhitespace() {
    // Space, tab, and line feed need no preprocessing. CR and FF do.
    input.consumeBytes { $0 == 0x20 || $0 == 0x09 || $0 == 0x0A }
    while input.peek().isWhitespace {
      input.consume()
    }
  }
}
