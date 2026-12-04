/// The parser of CSS Syntax Level 3, section 5 "Parsing".
///
/// Create one with text, already decoded, and call the entry point for what
/// that text is. An entry point consumes the text, so use one parser for one
/// call. Parsing never fails as a whole: what cannot be parsed is dropped the
/// way the specification says, and ``parseErrors`` lists what went wrong.
///
/// The parser knows the syntax only. It does not know which properties,
/// at-rules, or selectors exist, so everything that is well formed counts as
/// "valid in the current context"; whoever uses the result drops what it
/// does not recognize.
public struct CSSSyntaxParser: Sendable {
  /// How many blocks and functions may be open at once. Past this the
  /// contents of a block or function are dropped, so that hostile input
  /// cannot overflow the stack.
  static let maximumNestingDepth = 128

  var tokens: CSSTokenStream
  var nestingDepth = 0

  /// Creates a parser at the start of `text`.
  public init(_ text: String) {
    tokens = CSSTokenStream(tokenizer: CSSTokenizer(text))
  }

  /// The parse errors met so far, by the tokenizer and by the parser, in the
  /// order they were met.
  public var parseErrors: [CSSParseError] { tokens.parseErrors }

  /// "Parse a stylesheet" (section 5.4.3) and "parse a stylesheet's
  /// contents" (section 5.4.4), for text that is already decoded.
  ///
  /// - Returns: The stylesheet's rules.
  public mutating func parseStylesheet() -> [CSSRule] {
    consumeStylesheetContents()
  }

  /// "Parse a list of declarations" (section 5.4.5), as for the `style`
  /// attribute. At-rules in the list are dropped, as are declarations that
  /// are not well formed.
  public mutating func parseDeclarationList() -> [CSSDeclaration] {
    var declarations: [CSSDeclaration] = []
    while !tokens.isEmpty {
      tokens.discardWhitespace()
      switch tokens.next.kind {
      case .semicolon:
        tokens.consume()
      case .atKeyword:
        _ = consumeAtRule()
      default:
        if let declaration = consumeDeclaration() {
          declarations.append(declaration)
        }
      }
    }
    return declarations
  }

  /// "Parse a rule" (section 5.4.6).
  ///
  /// - Returns: The rule, or `nil` for the specification's syntax error: the
  ///   text is not exactly one rule.
  public mutating func parseRule() -> CSSRule? {
    tokens.discardWhitespace()
    let rule: CSSRule
    switch tokens.next.kind {
    case .endOfFile:
      return nil
    case .atKeyword:
      rule = .atRule(consumeAtRule())
    default:
      guard let qualifiedRule = consumeQualifiedRule() else { return nil }
      rule = .qualifiedRule(qualifiedRule)
    }
    tokens.discardWhitespace()
    return tokens.isEmpty ? rule : nil
  }

  /// "Parse a declaration" (section 5.4.7).
  ///
  /// - Returns: The declaration, or `nil` for the specification's syntax
  ///   error: the text is not exactly one declaration.
  public mutating func parseDeclaration() -> CSSDeclaration? {
    tokens.discardWhitespace()
    guard !tokens.isEmpty, let declaration = consumeDeclaration() else { return nil }
    tokens.discardWhitespace()
    return tokens.isEmpty ? declaration : nil
  }

  /// "Parse a component value" (section 5.4.8).
  ///
  /// - Returns: The component value, or `nil` for the specification's syntax
  ///   error: the text is empty or holds more than one component value.
  public mutating func parseComponentValue() -> CSSComponentValue? {
    tokens.discardWhitespace()
    guard !tokens.isEmpty else { return nil }
    let value = consumeComponentValue()
    tokens.discardWhitespace()
    return tokens.isEmpty ? value : nil
  }

  /// "Parse a list of component values" (section 5.4.9).
  public mutating func parseComponentValueList() -> [CSSComponentValue] {
    consumeComponentValueList()
  }

  /// "Parse a comma-separated list of component values" (section 5.4.10).
  ///
  /// - Returns: The component values between each pair of top-level commas.
  public mutating func parseCommaSeparatedComponentValueList() -> [[CSSComponentValue]] {
    var groups: [[CSSComponentValue]] = []
    while !tokens.isEmpty {
      groups.append(consumeComponentValueList(stopToken: .comma))
      tokens.consume()
    }
    return groups
  }
}
