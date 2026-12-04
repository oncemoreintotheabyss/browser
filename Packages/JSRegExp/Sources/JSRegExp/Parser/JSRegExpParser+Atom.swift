/// Atom (22.2.1) and, without [UnicodeMode], ExtendedAtom (B.1.2).
extension JSRegExpParser {
  /// Atom or ExtendedAtom. The caller has checked that a character is next and that it is not `|`
  /// or `)`.
  mutating func parseAtom() throws(JSRegExpSyntaxError) -> JSRegExpNode {
    switch peekASCII() {
    case ".":
      position += 1
      return .dot
    case "(": return try parseGroup()
    case "[": return .characterClass(try parseCharacterClass())
    case "\\": return try parseAtomEscape()
    case "*", "+", "?": throw error("Nothing to repeat")
    case "{": return try parseOpeningBrace()
    case "}", "]":
      guard !isUnicodeMode else { throw error("Lone quantifier bracket") }
      return .character(advance())
    default: return .character(advance())
    }
  }

  /// A `{` where an atom starts. Without [UnicodeMode] it is an ExtendedPatternCharacter, unless it
  /// begins an InvalidBracedQuantifier (B.1.2.1).
  private mutating func parseOpeningBrace() throws(JSRegExpSyntaxError) -> JSRegExpNode {
    let start = position
    guard !isUnicodeMode, try parseBracedQuantifier() == nil else {
      throw error("Nothing to repeat", at: start)
    }
    return .character(advance())
  }

  /// `\` AtomEscape, or without [UnicodeMode] the `\` of ExtendedAtom :: `\` [lookahead = c].
  private mutating func parseAtomEscape() throws(JSRegExpSyntaxError) -> JSRegExpNode {
    let start = position
    position += 1
    guard position < characters.count else { throw error("\\ at end of pattern", at: start) }
    if let reference = try parseBackreference() {
      return .backreference(reference)
    }
    if let escape = try parseCharacterClassEscape() {
      return .classEscape(escape)
    }
    if let value = try parseCharacterEscape() {
      return .character(value)
    }
    if !isUnicodeMode && next(is: "c") {
      return .character(0x5C)
    }
    throw error("Invalid escape", at: start)
  }

  /// DecimalEscape or `k` GroupName, or nil if neither is next. Without [UnicodeMode] a
  /// DecimalEscape greater than the number of groups is not a backreference (B.1.2, AtomEscape),
  /// and without [NamedCaptureGroups] `\k` is an identity escape.
  private mutating func parseBackreference() throws(JSRegExpSyntaxError)
    -> JSRegExpBackreference?
  {
    let start = position
    if let digit = peek(), (0x31...0x39).contains(digit) {
      var digits: [UInt32] = []
      while let character = peek(), (0x30...0x39).contains(character) {
        digits.append(character - 0x30)
        position += 1
      }
      let number = DecimalDigits(digits: digits)
      if number.value <= totalCaptureCount { return .numbered(number.value) }
      guard !isUnicodeMode else { throw error("Invalid backreference", at: start - 1) }
      position = start
      return nil
    }
    guard hasNamedCaptureGroups, consume("k") else { return nil }
    guard consume("<") else { throw error("Invalid named reference", at: start - 1) }
    let name = try parseGroupName()
    namedBackreferences.append((name, start - 1))
    return .named(name)
  }
}
