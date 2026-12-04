/// ClassSetExpression, with [UnicodeSetsMode]: ClassUnion, ClassIntersection, ClassSubtraction,
/// ClassSetRange, and ClassSetOperand (22.2.1), with their early errors (22.2.1.1).
extension JSRegExpParser {
  /// ClassContents `]` after the `[` or `[^` of a CharacterClass or NestedClass.
  mutating func parseClassSetContents(
    isNegated: Bool, start: Int
  ) throws(JSRegExpSyntaxError) -> JSRegExpCharacterClass {
    var operands: [JSRegExpClassOperand] = []
    var operation = JSRegExpClassOperation.union
    if !next(is: "]") {
      let first = try parseClassSetOperandOrRange()
      operands.append(first)
      operation = next(spells: "&&") ? .intersection : next(spells: "--") ? .subtraction : .union
      if operation == .union {
        try parseClassUnion(into: &operands, start: start)
      } else {
        if case .range = first { throw error("Invalid set operation in character class") }
        try parseClassSetOperation(operation, into: &operands, start: start)
      }
    }
    guard consume("]") else { throw error("Unterminated character class", at: start) }
    let characterClass = JSRegExpCharacterClass(
      isNegated: isNegated, operation: operation, operands: operands)
    if isNegated && characterClass.contentsMayContainStrings {
      throw error("A negated character class may not contain strings", at: start)
    }
    return characterClass
  }

  /// The rest of a ClassUnion: operands and ranges up to the `]`.
  private mutating func parseClassUnion(
    into operands: inout [JSRegExpClassOperand], start: Int
  ) throws(JSRegExpSyntaxError) {
    while !next(is: "]") {
      guard position < characters.count else {
        throw error("Unterminated character class", at: start)
      }
      if next(spells: "&&") || next(spells: "--") {
        throw error("Invalid set operation in character class")
      }
      operands.append(try parseClassSetOperandOrRange())
    }
  }

  /// The rest of a ClassIntersection or ClassSubtraction: `&&` or `--` and an operand, up to the
  /// `]`. The operators may not be mixed, and `&&` may not be followed by another `&`.
  private mutating func parseClassSetOperation(
    _ operation: JSRegExpClassOperation, into operands: inout [JSRegExpClassOperand], start: Int
  ) throws(JSRegExpSyntaxError) {
    let symbol = operation == .intersection ? "&&" : "--"
    while !next(is: "]") {
      guard position < characters.count else {
        throw error("Unterminated character class", at: start)
      }
      guard consume(spelling: symbol), !(operation == .intersection && next(is: "&")) else {
        throw error("Invalid set operation in character class")
      }
      operands.append(try parseClassSetOperand())
    }
  }

  /// A ClassSetOperand, or a ClassSetRange: two ClassSetCharacters separated by `-`.
  private mutating func parseClassSetOperandOrRange() throws(JSRegExpSyntaxError)
    -> JSRegExpClassOperand
  {
    let start = position
    let operand = try parseClassSetOperand()
    guard case .character(let lower) = operand, next(is: "-"), !next(spells: "--") else {
      return operand
    }
    position += 1
    guard case .character(let upper) = try parseClassSetOperand() else {
      throw error("Invalid character class range", at: start)
    }
    guard lower <= upper else { throw error("Range out of order in character class", at: start) }
    return .range(lower, upper)
  }

  /// ClassSetOperand: a NestedClass, a ClassStringDisjunction, or a ClassSetCharacter.
  private mutating func parseClassSetOperand() throws(JSRegExpSyntaxError) -> JSRegExpClassOperand {
    let start = position
    if consume("[") {
      let isNegated = consume("^")
      return .nestedClass(try parseClassSetContents(isNegated: isNegated, start: start))
    }
    if consume(spelling: "\\q{") {
      return .strings(try parseClassStringDisjunction(start: start))
    }
    if consume("\\") {
      if let escape = try parseCharacterClassEscape() { return .escape(escape) }
      position = start
    }
    return .character(try parseClassSetCharacter())
  }

  /// ClassStringDisjunctionContents `}` after the `\q{`: ClassStrings separated by `|`.
  private mutating func parseClassStringDisjunction(start: Int) throws(JSRegExpSyntaxError)
    -> [[UInt32]]
  {
    var strings: [[UInt32]] = [[]]
    while !consume("}") {
      guard position < characters.count else { throw error("Unterminated \\q{", at: start) }
      if consume("|") {
        strings.append([])
      } else {
        strings[strings.count - 1].append(try parseClassSetCharacter())
      }
    }
    return strings
  }
}
