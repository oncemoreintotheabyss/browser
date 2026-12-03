/// White space, line terminators, and comments: what separates tokens and never becomes one.
///
/// Spec: "White Space", "Line Terminators", "Comments", "Hashbang Comments", and Annex B.1.1
/// "HTML-like Comments".
extension JSLexer {
  private static let hashbang = Array("#!".utf8)
  private static let htmlOpenComment = Array("<!--".utf8)
  private static let htmlCloseComment = Array("-->".utf8)

  /// Skips everything up to the next token and returns whether a `LineTerminator` was among it.
  mutating func skipTrivia() throws(JSLexicalError) -> Bool {
    var sawLineTerminator = false
    if offset == 0 && isAt(Self.hashbang) {
      skipSingleLineComment()
    }
    while true {
      if consumeLineTerminatorSequence() {
        sawLineTerminator = true
      } else if skipWhiteSpace() {
        continue
      } else if try !skipComment(sawLineTerminator: &sawLineTerminator) {
        return sawLineTerminator
      }
    }
  }

  /// Skips a run of `WhiteSpace` and returns whether there was any.
  private mutating func skipWhiteSpace() -> Bool {
    let start = offset
    while let length = whiteSpaceLength() {
      offset += length
    }
    return offset > start
  }

  /// The byte length of the `WhiteSpace` code point at `offset`, or `nil` if there is none.
  private func whiteSpaceLength() -> Int? {
    guard let byte = peek() else { return nil }
    switch byte {
    case ASCII.tab, ASCII.verticalTab, ASCII.formFeed, ASCII.space:
      return 1
    case 0x80...:
      guard let (scalar, length) = peekScalar(), Self.isWhiteSpace(scalar) else { return nil }
      return length
    default:
      return nil
    }
  }

  /// Whether a non-ASCII code point is `WhiteSpace`: `<NBSP>`, `<ZWNBSP>`, or any Space_Separator.
  private static func isWhiteSpace(_ scalar: Unicode.Scalar) -> Bool {
    scalar == "\u{FEFF}" || scalar.properties.generalCategory == .spaceSeparator
  }

  /// Skips one comment if one starts at `offset`, and returns whether it did.
  private mutating func skipComment(sawLineTerminator: inout Bool) throws(JSLexicalError) -> Bool {
    switch peek() {
    case ASCII.slash:
      return try skipSlashComment(&sawLineTerminator)
    case ASCII.lessThan:
      guard sourceType == .script, isAt(Self.htmlOpenComment) else { return false }
    case ASCII.minus:
      // An HTML close comment is only a comment at the start of a line or of the source.
      guard sourceType == .script, sawLineTerminator || !hasScannedToken else { return false }
      guard isAt(Self.htmlCloseComment) else { return false }
    default:
      return false
    }
    skipSingleLineComment()
    return true
  }

  /// Skips a `//` or `/* */` comment if one starts at `offset`, and returns whether it did.
  private mutating func skipSlashComment(_ sawNewLine: inout Bool) throws(JSLexicalError) -> Bool {
    switch peek(1) {
    case ASCII.slash:
      skipSingleLineComment()
      return true
    case ASCII.asterisk:
      try skipMultiLineComment(sawLineTerminator: &sawNewLine)
      return true
    default:
      return false
    }
  }

  /// Skips to the end of the line, leaving the line terminator.
  private mutating func skipSingleLineComment() {
    while peek() != nil, lineTerminatorSequenceLength() == nil {
      offset += 1
    }
  }

  /// Skips a `/* */` comment, noting whether it contains a line terminator.
  private mutating func skipMultiLineComment(sawLineTerminator: inout Bool) throws(JSLexicalError) {
    let start = position
    offset += 2
    while let byte = peek() {
      if byte == ASCII.asterisk && peek(1) == ASCII.slash {
        offset += 2
        return
      }
      if consumeLineTerminatorSequence() {
        sawLineTerminator = true
      } else {
        offset += 1
      }
    }
    throw JSLexicalError(kind: .unterminatedComment, position: start)
  }
}
