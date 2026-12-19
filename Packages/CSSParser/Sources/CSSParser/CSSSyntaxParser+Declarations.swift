import Infra

extension CSSSyntaxParser {
  /// "Consume a declaration" (section 5.5.6).
  ///
  /// - Returns: The declaration, or `nil` where the specification returns
  ///   nothing.
  mutating func consumeDeclaration(nested: Bool = false) -> CSSDeclaration? {
    guard case .identifier(let name) = tokens.next.kind else {
      consumeRemnantsOfBadDeclaration(nested: nested)
      return nil
    }
    let start = tokens.consume().sourceRange.lowerBound
    tokens.discardWhitespace()
    guard tokens.next.kind == .colon else {
      consumeRemnantsOfBadDeclaration(nested: nested)
      return nil
    }
    tokens.consume()
    tokens.discardWhitespace()

    let valueStart = tokens.next.sourceRange.lowerBound
    var value = consumeComponentValueList(stopToken: .semicolon, nested: nested)
    Self.removeTrailingWhitespace(from: &value)
    let end = value.last?.sourceRange.upperBound ?? valueStart
    let isImportant = Self.removeImportant(from: &value)
    Self.removeTrailingWhitespace(from: &value)
    let valueRange = valueStart..<(value.last?.sourceRange.upperBound ?? valueStart)

    var declaration = CSSDeclaration(
      name: name, value: value, isImportant: isImportant, sourceRange: start..<end)
    if name.hasPrefix("--") {
      declaration.originalText = tokens.sourceText(in: valueRange)
    } else if Self.hasCurlyBracketBlockAmongOtherValues(value) {
      // A top-level `{}`-block is only allowed as the whole value.
      return nil
    } else if name.isASCIICaseInsensitiveMatch("unicode-range") {
      declaration.value = consumeUnicodeRangeValue(in: valueRange)
    }
    return declaration
  }

  /// "Consume the remnants of a bad declaration" (section 5.5.6).
  mutating func consumeRemnantsOfBadDeclaration(nested: Bool) {
    while true {
      switch tokens.next.kind {
      case .endOfFile, .semicolon:
        tokens.consume()
        return
      case .rightCurlyBracket where nested:
        return
      default:
        _ = consumeComponentValue()
      }
    }
  }

  /// "Consume the value of a unicode-range descriptor" (section 5.5.11):
  /// tokenizes the source text of a value again, this time with unicode
  /// ranges allowed.
  ///
  /// The specification tokenizes the text of everything "consume a list of
  /// component values" returned, which still has the `!important` in it.
  /// This tokenizes the text of the value, so that the important flag and
  /// the value stay apart as they do for every other declaration.
  private func consumeUnicodeRangeValue(in valueRange: Range<Int>) -> [CSSComponentValue] {
    var parser = self
    parser.tokens = tokens.tokenizedWithUnicodeRangesAllowed(in: valueRange)
    return parser.consumeComponentValueList()
  }

  private static func removeTrailingWhitespace(from value: inout [CSSComponentValue]) {
    while value.last?.isWhitespace == true {
      value.removeLast()
    }
  }

  /// Removes the `!important` that ends `value`, when there is one.
  ///
  /// `value` must not end in whitespace.
  ///
  /// - Returns: Whether there was one.
  private static func removeImportant(from value: inout [CSSComponentValue]) -> Bool {
    guard case .identifier(let name) = value.last?.tokenKind,
      name.isASCIICaseInsensitiveMatch("important")
    else { return false }
    // Whitespace is allowed between the `!` and the `important`.
    guard
      let bang = value.dropLast().lastIndex(where: { !$0.isWhitespace }),
      value[bang].tokenKind == .delimiter("!")
    else { return false }
    value.removeSubrange(bang...)
    return true
  }

  /// Whether `value` has a `{}`-block at its top level along with anything
  /// else that is not whitespace.
  private static func hasCurlyBracketBlockAmongOtherValues(_ value: [CSSComponentValue]) -> Bool {
    let hasCurlyBracketBlock = value.contains { component in
      if case .block(let block) = component { block.kind == .curlyBracket } else { false }
    }
    return hasCurlyBracketBlock && value.count { !$0.isWhitespace } > 1
  }
}
