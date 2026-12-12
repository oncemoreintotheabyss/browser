import CSSParser

extension SelectorParser {
  /// Whether `values` hold, at any depth, a token that `<any-value>` does
  /// not allow (CSS Syntax Level 3): a bad string, a bad URL, or a closing
  /// bracket that closes nothing.
  ///
  /// A forgiving selector list forgives what is not a selector, but its
  /// argument is still an `<any-value>`: `:is([a)`, whose `[` swallows the
  /// `)`, is invalid.
  static func containsBadToken(_ values: some Collection<CSSComponentValue>) -> Bool {
    values.contains { value in
      switch value {
      case .block(let block): containsBadToken(block.value)
      case .function(let function): containsBadToken(function.value)
      case .token(let token): isBad(token.kind)
      }
    }
  }

  private static func isBad(_ kind: CSSToken.Kind) -> Bool {
    switch kind {
    case .badString, .badURL, .rightCurlyBracket, .rightParenthesis, .rightSquareBracket: true
    default: false
    }
  }
}
