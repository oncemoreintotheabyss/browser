/// Turns ECMAScript source text into tokens, one at a time, under the goal symbol the caller names.
///
/// The parser drives it:
///
///     var lexer = JSLexer(source: "a = b / c", sourceType: .script)
///     let token = try lexer.nextToken(goal: .inputElementRegExp)
///
/// A lexer is a value. To look ahead, or to scan the same text again under another goal, copy it and
/// throw the copy away; copying does not copy the source text.
public struct JSLexer: Sendable {
  /// The source text as generalized UTF-8 (WTF-8): UTF-8, except that a lone surrogate in source
  /// given as code units is encoded as its own three bytes.
  let source: [UInt8]

  /// Whether the source is a Script or a Module.
  public let sourceType: JSSourceType

  /// UTF-8 offset of the next code point to scan.
  var offset = 0

  /// Line number of `offset`, starting at 1.
  var line = 1

  /// UTF-8 offset of the first code point of the current line.
  var lineStartOffset = 0

  /// Whether any token has been returned yet. An HTML close comment may start the source.
  var hasScannedToken = false

  public init(source: String, sourceType: JSSourceType) {
    self.source = Array(source.utf8)
    self.sourceType = sourceType
  }

  /// A lexer over source text given as UTF-16 code units, which may hold lone surrogates: the
  /// source of `eval` and of a function made at run time, whose code points (StringToCodePoints)
  /// may be surrogates. Offsets and columns count the bytes of the source's generalized UTF-8.
  public init(codeUnits: some Collection<UInt16>, sourceType: JSSourceType) {
    self.source = GeneralizedUTF8.encode(codeUnits)
    self.sourceType = sourceType
  }

  /// The position of the next code point the lexer will look at.
  public var position: JSSourcePosition {
    JSSourcePosition(utf8Offset: offset, line: line, utf8Column: offset - lineStartOffset)
  }

  /// Skips white space, line terminators, and comments, then scans one token under `goal`.
  ///
  /// At the end of the source it returns an `endOfFile` token, and keeps returning it.
  /// When it throws, the lexer is left where it was before the call.
  public mutating func nextToken(goal: JSLexicalGoal) throws(JSLexicalError) -> JSToken {
    let saved = (offset: offset, line: line, lineStartOffset: lineStartOffset)
    do {
      let isPrecededByLineTerminator = try skipTrivia()
      let start = position
      let kind = try scanTokenKind(goal: goal)
      hasScannedToken = true
      return JSToken(
        kind: kind,
        start: start,
        endOffset: offset,
        isPrecededByLineTerminator: isPrecededByLineTerminator
      )
    } catch {
      offset = saved.offset
      line = saved.line
      lineStartOffset = saved.lineStartOffset
      throw error
    }
  }

  /// Scans the token that starts at `offset`, which is not white space or a comment.
  private mutating func scanTokenKind(goal: JSLexicalGoal) throws(JSLexicalError) -> JSTokenKind {
    guard let byte = peek() else { return .endOfFile }
    switch byte {
    case _ where ASCII.isIdentifierStart(byte), ASCII.backslash, 0x80...:
      return .identifierName(try scanIdentifierName())
    case ASCII.zero...ASCII.nine:
      return .numericLiteral(try scanNumericLiteral())
    case ASCII.dot:
      guard let next = peek(1), ASCII.isDecimalDigit(next) else {
        return .punctuator(try scanPunctuator())
      }
      return .numericLiteral(try scanNumericLiteral())
    case ASCII.singleQuote, ASCII.doubleQuote:
      return .stringLiteral(try scanStringLiteral())
    case ASCII.numberSign:
      return .privateIdentifier(try scanPrivateIdentifier())
    default:
      return try scanGoalDependentTokenKind(startingWith: byte, goal: goal)
    }
  }

  /// Scans a token whose kind may depend on the goal symbol: one that starts with `/`, `}`, or `` ` ``,
  /// or any other punctuator.
  private mutating func scanGoalDependentTokenKind(
    startingWith byte: UInt8,
    goal: JSLexicalGoal
  ) throws(JSLexicalError) -> JSTokenKind {
    switch byte {
    case ASCII.backtick:
      .template(try scanTemplate())
    case ASCII.rightBrace where goal.allowsTemplateTail:
      .template(try scanTemplate())
    case ASCII.slash where goal.allowsRegularExpression:
      .regularExpressionLiteral(try scanRegularExpression())
    default:
      .punctuator(try scanPunctuator())
    }
  }

  /// A lexical error at the current position.
  func error(_ kind: JSLexicalError.Kind) -> JSLexicalError {
    JSLexicalError(kind: kind, position: position)
  }
}
