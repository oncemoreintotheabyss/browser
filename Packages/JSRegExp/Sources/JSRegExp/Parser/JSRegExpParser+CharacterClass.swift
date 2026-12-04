/// CharacterClass without [UnicodeSetsMode]: NonemptyClassRanges, ClassAtom, and ClassEscape
/// (22.2.1, B.1.2), with the early errors on ranges (22.2.1.1, B.1.2.1).
extension JSRegExpParser {
  /// A CharacterClass, at its `[`.
  mutating func parseCharacterClass() throws(JSRegExpSyntaxError) -> JSRegExpCharacterClass {
    let start = position
    position += 1
    let isNegated = consume("^")
    if isUnicodeSetsMode {
      return try parseClassSetContents(isNegated: isNegated, start: start)
    }
    var operands: [JSRegExpClassOperand] = []
    while !consume("]") {
      guard position < characters.count else {
        throw error("Unterminated character class", at: start)
      }
      try parseClassRange(into: &operands)
    }
    return JSRegExpCharacterClass(isNegated: isNegated, operands: operands)
  }

  /// A ClassAtom, or two separated by `-`. Without [UnicodeMode], a range with a class escape at
  /// either end is the union of both ends and `-` (B.1.2.8.1 CharacterRangeOrUnion).
  private mutating func parseClassRange(
    into operands: inout [JSRegExpClassOperand]
  ) throws(JSRegExpSyntaxError) {
    let start = position
    let first = try parseClassAtom()
    guard next(is: "-"), let after = peek(1), after != 0x5D else {
      operands.append(first)
      return
    }
    position += 1
    let second = try parseClassAtom()
    guard case .character(let lower) = first, case .character(let upper) = second else {
      guard !isUnicodeMode else { throw error("Invalid character class range", at: start) }
      operands += [first, .character(0x2D), second]
      return
    }
    guard lower <= upper else { throw error("Range out of order in character class", at: start) }
    operands.append(.range(lower, upper))
  }

  /// ClassAtom: a character, or `\` ClassEscape.
  private mutating func parseClassAtom() throws(JSRegExpSyntaxError) -> JSRegExpClassOperand {
    guard consume("\\") else { return .character(advance()) }
    return try parseClassEscape()
  }

  /// ClassEscape after the `\`. Without [UnicodeMode], a `\` before a `c` that does not start a
  /// control escape is itself the character (B.1.2, ClassAtomNoDash).
  private mutating func parseClassEscape() throws(JSRegExpSyntaxError) -> JSRegExpClassOperand {
    let start = position - 1
    guard position < characters.count else { throw error("\\ at end of pattern", at: start) }
    if consume("b") {
      return .character(0x08)
    }
    if let escape = try parseCharacterClassEscape() {
      return .escape(escape)
    }
    if let value = try parseCharacterEscape(isClassEscape: true) {
      return .character(value)
    }
    if !isUnicodeMode && next(is: "c") {
      return .character(0x5C)
    }
    throw error("Invalid class escape", at: start)
  }
}
