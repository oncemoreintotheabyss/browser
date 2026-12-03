/// The token stream of CSS Syntax Level 3, section 5.3 "Token Streams".
///
/// The specification describes a list of tokens made before parsing begins
/// and notes that one token of lookahead is all the parser uses. This stream
/// tokenizes in lockstep instead: it holds the tokenizer and the next token.
///
/// The stream is a value. To "mark" it, copy it; to "restore a mark", assign
/// the copy back. Restoring also forgets the parse errors met since the mark,
/// so parsing the same tokens again does not record them twice.
struct CSSTokenStream: Sendable {
  private var tokenizer: CSSTokenizer
  private let unicodeRangesAllowed: Bool
  private let endOffset: Int?

  /// The specification's "next token". At the end of the stream it is an
  /// end-of-file token.
  private(set) var next: CSSToken

  /// The offset just past the last token consumed.
  private(set) var consumedEnd: Int

  /// Creates a stream of the tokens `tokenizer` has left.
  ///
  /// - Parameters:
  ///   - unicodeRangesAllowed: Whether to tokenize with unicode ranges
  ///     allowed.
  ///   - endOffset: Where the stream ends, when that is before the end of the
  ///     tokenizer's text.
  init(tokenizer: CSSTokenizer, unicodeRangesAllowed: Bool = false, endOffset: Int? = nil) {
    self.tokenizer = tokenizer
    self.unicodeRangesAllowed = unicodeRangesAllowed
    self.endOffset = endOffset
    next = CSSToken(kind: .endOfFile, sourceRange: 0..<0)
    consumedEnd = 0
    advance()
    consumedEnd = next.sourceRange.lowerBound
  }

  /// The parse errors of the tokenizer and of the parser, in the order they
  /// were met.
  var parseErrors: [CSSParseError] { tokenizer.parseErrors }

  /// The specification's "empty".
  var isEmpty: Bool { next.kind == .endOfFile }

  /// The specification's "consume a token". Consuming the end-of-file token
  /// leaves the stream where it is.
  @discardableResult
  mutating func consume() -> CSSToken {
    let token = next
    if token.kind != .endOfFile {
      consumedEnd = token.sourceRange.upperBound
      advance()
    }
    return token
  }

  /// The specification's "discard whitespace".
  mutating func discardWhitespace() {
    while next.kind == .whitespace {
      consume()
    }
  }

  /// A stream over the same text from `range.lowerBound` to
  /// `range.upperBound`, tokenized with unicode ranges allowed.
  func tokenizedWithUnicodeRangesAllowed(in range: Range<Int>) -> CSSTokenStream {
    var tokenizer = tokenizer
    tokenizer.seek(to: range.lowerBound)
    return CSSTokenStream(
      tokenizer: tokenizer, unicodeRangesAllowed: true, endOffset: range.upperBound)
  }

  /// The original text between two offsets.
  func sourceText(in range: Range<Int>) -> String {
    tokenizer.sourceText(in: range)
  }

  mutating func recordParseError(_ kind: CSSParseError.Kind, at offset: Int) {
    tokenizer.recordParseError(kind, at: offset)
  }

  private mutating func advance() {
    let token = tokenizer.nextToken(unicodeRangesAllowed: unicodeRangesAllowed)
    if let endOffset, token.sourceRange.lowerBound >= endOffset {
      next = CSSToken(kind: .endOfFile, sourceRange: endOffset..<endOffset)
    } else {
      next = token
    }
  }
}
