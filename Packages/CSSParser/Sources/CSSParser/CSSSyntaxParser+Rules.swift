extension CSSSyntaxParser {
  /// "Consume a stylesheet's contents" (section 5.5.1).
  mutating func consumeStylesheetContents() -> [CSSRule] {
    var rules: [CSSRule] = []
    while true {
      switch tokens.next.kind {
      case .endOfFile:
        return rules
      case .cdc, .cdo, .whitespace:
        tokens.consume()
      case .atKeyword:
        rules.append(.atRule(consumeAtRule()))
      default:
        if let rule = consumeQualifiedRule() {
          rules.append(.qualifiedRule(rule))
        }
      }
    }
  }

  /// "Consume an at-rule" (section 5.5.2). The next token is an at-keyword
  /// token.
  ///
  /// The specification returns nothing for an at-rule that is not valid in
  /// the current context. Every at-rule is valid to this parser, so this
  /// always returns one.
  mutating func consumeAtRule(nested: Bool = false) -> CSSAtRule {
    let keyword = tokens.consume()
    guard case .atKeyword(let name) = keyword.kind else {
      preconditionFailure("consumeAtRule() needs the next token to be an at-keyword token")
    }
    let start = keyword.sourceRange.lowerBound
    var prelude: [CSSComponentValue] = []
    var childRules: [CSSRule]?

    scan: while true {
      switch tokens.next.kind {
      case .endOfFile, .semicolon:
        tokens.consume()
        break scan
      case .leftCurlyBracket:
        childRules = consumeBlock()
        break scan
      case .rightCurlyBracket where nested:
        break scan
      default:
        // This includes a `}` outside of any block, which is an ordinary
        // token to "consume a component value".
        prelude.append(consumeComponentValue())
      }
    }
    return CSSAtRule(
      name: name,
      prelude: prelude,
      childRules: childRules,
      sourceRange: start..<tokens.consumedEnd
    )
  }

  /// "Consume a qualified rule" (section 5.5.3).
  ///
  /// - Returns: The rule, or `nil` where the specification returns nothing.
  ///   It never returns the specification's "invalid rule error", because
  ///   every rule is valid in the current context to this parser.
  mutating func consumeQualifiedRule(
    stopToken: CSSToken.Kind? = nil,
    nested: Bool = false
  ) -> CSSQualifiedRule? {
    let start = tokens.next.sourceRange.lowerBound
    var prelude: [CSSComponentValue] = []

    while true {
      let next = tokens.next
      if next.kind == .endOfFile || next.kind == stopToken {
        tokens.recordParseError(.incompleteQualifiedRule, at: next.sourceRange.lowerBound)
        return nil
      }
      switch next.kind {
      case .leftCurlyBracket:
        return consumeBlockOfQualifiedRule(prelude: prelude, start: start, nested: nested)
      case .rightCurlyBracket:
        tokens.recordParseError(.unexpectedRightCurlyBracket, at: next.sourceRange.lowerBound)
        if nested {
          return nil
        }
        prelude.append(.token(tokens.consume()))
      default:
        prelude.append(consumeComponentValue())
      }
    }
  }

  /// The `{` step of "consume a qualified rule". The next token is the `{`.
  private mutating func consumeBlockOfQualifiedRule(
    prelude: [CSSComponentValue],
    start: Int,
    nested: Bool
  ) -> CSSQualifiedRule? {
    // A rule whose prelude starts like a custom property (`--name:`) is a
    // custom property declaration that went wrong, never a rule.
    if Self.startsLikeCustomProperty(prelude) {
      if nested {
        consumeRemnantsOfBadDeclaration(nested: true)
      } else {
        _ = consumeBlock()
      }
      return nil
    }

    var childRules = consumeBlock()
    var declarations: [CSSDeclaration] = []
    if case .nestedDeclarations(let first) = childRules.first {
      declarations = first
      childRules.removeFirst()
    }
    return CSSQualifiedRule(
      prelude: prelude,
      declarations: declarations,
      childRules: childRules,
      sourceRange: start..<tokens.consumedEnd
    )
  }

  /// Whether the first two values of `prelude` that are not whitespace are
  /// an identifier starting with `--` and a colon.
  private static func startsLikeCustomProperty(_ prelude: [CSSComponentValue]) -> Bool {
    let firstTwo = prelude.lazy.filter { !$0.isWhitespace }.prefix(2).map(\.tokenKind)
    guard firstTwo.count == 2, case .identifier(let name) = firstTwo.first else { return false }
    return name.hasPrefix("--") && firstTwo.last == .colon
  }

  /// "Consume a block" (section 5.5.4). The next token is a `{`.
  ///
  /// - Returns: The block's contents, where a run of declarations is a
  ///   ``CSSRule/nestedDeclarations(_:)``.
  mutating func consumeBlock() -> [CSSRule] {
    tokens.consume()
    nestingDepth += 1
    defer { nestingDepth -= 1 }
    guard nestingDepth <= Self.maximumNestingDepth else {
      tokens.recordParseError(.nestingTooDeep, at: tokens.next.sourceRange.lowerBound)
      _ = discardTokens(through: .rightCurlyBracket)
      return []
    }

    let contents = consumeBlockContents()
    // The `}`, unless the input ended first.
    tokens.consume()
    return contents
  }

  /// "Consume a block's contents" (section 5.5.5).
  ///
  /// The specification returns "a list of rules and lists of declarations".
  /// Here a list of declarations is a ``CSSRule/nestedDeclarations(_:)``.
  mutating func consumeBlockContents() -> [CSSRule] {
    var rules: [CSSRule] = []
    var declarations: [CSSDeclaration] = []

    func appendDeclarations() {
      if !declarations.isEmpty {
        rules.append(.nestedDeclarations(declarations))
        declarations = []
      }
    }

    while true {
      switch tokens.next.kind {
      case .semicolon, .whitespace:
        tokens.consume()
      case .endOfFile, .rightCurlyBracket:
        // The specification's text returns the rules here without the
        // declarations still waiting, which would lose the declarations of
        // every ordinary style rule. They are appended first.
        appendDeclarations()
        return rules
      case .atKeyword:
        appendDeclarations()
        rules.append(.atRule(consumeAtRule(nested: true)))
      default:
        // Anything that does not start with an identifier cannot be a
        // declaration, so there is no need to try it as one first.
        let mark = tokens
        if case .identifier = mark.next.kind, let declaration = consumeDeclaration(nested: true) {
          declarations.append(declaration)
        } else {
          tokens = mark
          if let rule = consumeQualifiedRule(stopToken: .semicolon, nested: true) {
            appendDeclarations()
            rules.append(.qualifiedRule(rule))
          }
        }
      }
    }
  }
}

extension CSSComponentValue {
  /// The kind of the token when this is a preserved token, and `nil` when
  /// it is a function or a block. For matching a grammar against component
  /// values without unwrapping each one.
  public var tokenKind: CSSToken.Kind? {
    if case .token(let token) = self { token.kind } else { nil }
  }

  /// Whether this is a whitespace token.
  public var isWhitespace: Bool { tokenKind == .whitespace }
}
