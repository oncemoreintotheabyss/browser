extension CSSSyntaxParser {
  /// "Consume a list of component values" (section 5.5.7).
  mutating func consumeComponentValueList(
    stopToken: CSSToken.Kind? = nil,
    nested: Bool = false
  ) -> [CSSComponentValue] {
    var values: [CSSComponentValue] = []
    while true {
      let next = tokens.next
      if next.kind == .endOfFile || next.kind == stopToken {
        return values
      }
      if next.kind == .rightCurlyBracket {
        if nested {
          return values
        }
        tokens.recordParseError(.unexpectedRightCurlyBracket, at: next.sourceRange.lowerBound)
        values.append(.token(tokens.consume()))
      } else {
        values.append(consumeComponentValue())
      }
    }
  }

  /// "Consume a component value" (section 5.5.8).
  mutating func consumeComponentValue() -> CSSComponentValue {
    switch tokens.next.kind {
    case .function: .function(consumeFunction())
    case .leftCurlyBracket:
      .block(consumeSimpleBlock(.curlyBracket, endingToken: .rightCurlyBracket))
    case .leftParenthesis: .block(consumeSimpleBlock(.parenthesis, endingToken: .rightParenthesis))
    case .leftSquareBracket:
      .block(consumeSimpleBlock(.squareBracket, endingToken: .rightSquareBracket))
    default: .token(tokens.consume())
    }
  }

  /// "Consume a simple block" (section 5.5.9). The next token is the opening
  /// bracket of `kind`.
  private mutating func consumeSimpleBlock(
    _ kind: CSSSimpleBlock.Kind,
    endingToken: CSSToken.Kind
  ) -> CSSSimpleBlock {
    let start = tokens.consume().sourceRange.lowerBound
    let (value, end) = consumeComponentValues(through: endingToken)
    return CSSSimpleBlock(kind: kind, value: value, sourceRange: start..<end)
  }

  /// "Consume a function" (section 5.5.10). The next token is a function
  /// token.
  private mutating func consumeFunction() -> CSSFunction {
    let token = tokens.consume()
    guard case .function(let name) = token.kind else {
      preconditionFailure("consumeFunction() needs the next token to be a function token")
    }
    let (value, end) = consumeComponentValues(through: .rightParenthesis)
    return CSSFunction(name: name, value: value, sourceRange: token.sourceRange.lowerBound..<end)
  }

  /// Consumes the component values of a block or function, and the token
  /// that ends it. The input ending first ends it too.
  ///
  /// - Returns: The component values, and the offset just past the ending
  ///   token.
  private mutating func consumeComponentValues(
    through endingToken: CSSToken.Kind
  ) -> (values: [CSSComponentValue], end: Int) {
    nestingDepth += 1
    defer { nestingDepth -= 1 }
    guard nestingDepth <= Self.maximumNestingDepth else {
      tokens.recordParseError(.nestingTooDeep, at: tokens.next.sourceRange.lowerBound)
      return ([], discardTokens(through: endingToken))
    }

    var values: [CSSComponentValue] = []
    while true {
      let next = tokens.next
      if next.kind == .endOfFile {
        return (values, next.sourceRange.lowerBound)
      }
      if next.kind == endingToken {
        return (values, tokens.consume().sourceRange.upperBound)
      }
      values.append(consumeComponentValue())
    }
  }

  /// Discards what ``consumeComponentValues(through:)`` would consume,
  /// without recursion: the tokens up to and including the one that ends the
  /// block or function, however deep the blocks and functions inside it go.
  ///
  /// - Returns: The offset just past the last token discarded.
  private mutating func discardTokens(through endingToken: CSSToken.Kind) -> Int {
    // The ending tokens of the blocks and functions that are open, innermost
    // last. A closing bracket that is not the innermost one's ending token
    // is an ordinary token, as it is to "consume a simple block".
    var endingTokens = [endingToken]
    while true {
      let token = tokens.consume()
      if token.kind == .endOfFile {
        return token.sourceRange.lowerBound
      }
      if token.kind == endingTokens.last {
        endingTokens.removeLast()
        if endingTokens.isEmpty {
          return token.sourceRange.upperBound
        }
      } else if let opened = Self.endingToken(ofBlockOrFunctionOpenedBy: token.kind) {
        endingTokens.append(opened)
      }
    }
  }

  /// The token that ends the block or function `kind` opens, or `nil` when
  /// `kind` opens neither.
  private static func endingToken(ofBlockOrFunctionOpenedBy kind: CSSToken.Kind) -> CSSToken.Kind? {
    switch kind {
    case .function, .leftParenthesis: .rightParenthesis
    case .leftCurlyBracket: .rightCurlyBracket
    case .leftSquareBracket: .rightSquareBracket
    default: nil
    }
  }
}
