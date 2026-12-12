import CSSParser

extension SelectorParser {
  /// "Parse as a forgiving selector list" (section 16.1): the selectors of
  /// the list that are valid, and the text of the ones that are not, as
  /// ``ForgivenSelector``s. It may be empty. An argument that is only
  /// whitespace is the empty list.
  ///
  /// - Returns: `nil` when the argument holds a bad token, which no
  ///   forgiving is for.
  func parseForgivingSelectorList(
    _ values: ArraySlice<CSSComponentValue>,
    context: SelectorContext
  ) -> SelectorList? {
    guard !Self.containsBadToken(values) else { return nil }
    guard values.contains(where: { !$0.isWhitespace }) else { return SelectorList([]) }
    var list = SelectorList([])
    for (position, group) in Self.commaSeparatedGroups(of: values).enumerated() {
      if let selector = parseLogicalArgument(group, context: context) {
        list.selectors.append(selector)
      } else if let text = sourceText(of: group) {
        list.forgivenSelectors.append(ForgivenSelector(text: text, position: position))
      }
    }
    return list
  }

  /// The text `values` were parsed from, without the whitespace around
  /// them, or `nil` when the parser has no ``source``.
  private func sourceText(of values: ArraySlice<CSSComponentValue>) -> String? {
    guard let source else { return nil }
    guard let first = values.first(where: { !$0.isWhitespace }),
      let last = values.last(where: { !$0.isWhitespace })
    else { return "" }
    let utf8 = source.utf8
    let start = utf8.index(utf8.startIndex, offsetBy: first.sourceRange.lowerBound)
    let end = utf8.index(utf8.startIndex, offsetBy: last.sourceRange.upperBound)
    return String(decoding: utf8[start..<end], as: UTF8.self)
  }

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
