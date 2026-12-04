import CSSParser

extension SelectorParser {
  /// Parses an `<attribute-selector>` from the contents of its `[]` block.
  func parseAttributeSelector(_ contents: [CSSComponentValue]) -> AttributeSelector? {
    var cursor = SelectorCursor(contents[...])
    cursor.skipWhitespace()
    let prefix = Self.parseNamespacePrefix(&cursor, nameMayBeUniversal: false)
    guard let namespace = attributeNamespace(for: prefix), let name = cursor.consumeIdentifier()
    else { return nil }
    cursor.skipWhitespace()

    var selector = AttributeSelector(
      namespace: namespace,
      name: SelectorName(name),
      comparison: nil
    )
    if cursor.isAtEnd {
      return selector
    }
    guard let matcher = Self.parseAttributeMatcher(&cursor) else { return nil }
    cursor.skipWhitespace()
    guard let value = Self.parseAttributeValue(&cursor) else { return nil }
    cursor.skipWhitespace()
    guard let caseSensitivity = Self.parseAttributeModifier(&cursor) else { return nil }
    cursor.skipWhitespace()
    guard cursor.isAtEnd else { return nil }
    selector.comparison = AttributeSelector.Comparison(
      matcher: matcher,
      value: value,
      caseSensitivity: caseSensitivity
    )
    return selector
  }

  /// Parses an `<attr-matcher>`: `=`, or one of `~|^$*` directly followed
  /// by `=`.
  private static func parseAttributeMatcher(
    _ cursor: inout SelectorCursor
  ) -> AttributeSelector.Matcher? {
    if cursor.isDelimiter("=") {
      cursor.consume()
      return .equals
    }
    guard cursor.isDelimiter("=", at: 1) else { return nil }
    let matcher: AttributeSelector.Matcher
    switch cursor.kind() {
    case .delimiter("~"): matcher = .includes
    case .delimiter("|"): matcher = .dashMatch
    case .delimiter("^"): matcher = .prefix
    case .delimiter("$"): matcher = .suffix
    case .delimiter("*"): matcher = .substring
    default: return nil
    }
    cursor.consume(count: 2)
    return matcher
  }

  /// Parses an attribute's value: an identifier or a string.
  private static func parseAttributeValue(_ cursor: inout SelectorCursor) -> String? {
    switch cursor.kind() {
    case .identifier(let value), .string(let value):
      cursor.consume()
      return value
    default:
      return nil
    }
  }

  /// Parses an optional `<attr-modifier>`: `i` or `s`, in either case.
  ///
  /// - Returns: `nil` for an identifier that is neither.
  private static func parseAttributeModifier(
    _ cursor: inout SelectorCursor
  ) -> AttributeSelector.CaseSensitivity? {
    guard let modifier = cursor.consumeIdentifier() else { return .documentLanguage }
    switch modifier {
    case "i", "I": return .insensitive
    case "s", "S": return .sensitive
    default: return nil
    }
  }
}
