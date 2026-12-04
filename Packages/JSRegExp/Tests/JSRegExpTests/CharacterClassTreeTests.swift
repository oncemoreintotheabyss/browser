import Testing

@testable import JSRegExp

@Suite struct CharacterClassTreeTests {
  private func characterClass(_ pattern: String, _ flags: String = "") throws
    -> JSRegExpCharacterClass?
  {
    guard case .characterClass(let result) = try root(pattern, flags) else { return nil }
    return result
  }

  @Test func rangesAndAtoms() throws {
    #expect(
      try characterClass("[a-z_\\d-]")
        == JSRegExpCharacterClass(
          isNegated: false,
          operands: [.range(0x61, 0x7A), .character(0x5F), .escape(.digit), .character(0x2D)]))
  }

  @Test func negatedAndEmpty() throws {
    #expect(try characterClass("[^]") == JSRegExpCharacterClass(isNegated: true, operands: []))
    #expect(try characterClass("[]") == JSRegExpCharacterClass(isNegated: false, operands: []))
  }

  @Test func backspaceAndDash() throws {
    #expect(
      try characterClass("[\\b\\-]", "u")
        == JSRegExpCharacterClass(
          isNegated: false, operands: [.character(8), .character(0x2D)]))
  }

  @Test func annexBRangeWithClassEscapeIsAUnion() throws {
    #expect(
      try characterClass("[\\d-z]")
        == JSRegExpCharacterClass(
          isNegated: false, operands: [.escape(.digit), .character(0x2D), .character(0x7A)]))
  }

  @Test func annexBControlEscapesInClasses() throws {
    #expect(
      try characterClass("[\\c1\\c_\\c*]")
        == JSRegExpCharacterClass(
          isNegated: false,
          operands: [
            .character(0x11), .character(0x1F), .character(0x5C), .character(0x63),
            .character(0x2A),
          ]))
  }

  @Test func annexBOctalInClass() throws {
    #expect(
      try characterClass("[\\1\\8\\377\\400]")
        == JSRegExpCharacterClass(
          isNegated: false,
          operands: [
            .character(1), .character(0x38), .character(0xFF), .character(0x20),
            .character(0x30),
          ]))
  }

  @Test func setOperations() throws {
    #expect(
      try characterClass("[\\p{L}&&[a-z]]", "v")
        == JSRegExpCharacterClass(
          isNegated: false, operation: .intersection,
          operands: [
            .escape(.property(.generalCategory("Letter"))),
            .nestedClass(JSRegExpCharacterClass(isNegated: false, operands: [.range(0x61, 0x7A)])),
          ]))
    #expect(
      try characterClass("[\\w--_--\\d]", "v")
        == JSRegExpCharacterClass(
          isNegated: false, operation: .subtraction,
          operands: [.escape(.word), .character(0x5F), .escape(.digit)]))
  }

  @Test func classStrings() throws {
    #expect(
      try characterClass("[\\q{abc|d|}x]", "v")
        == JSRegExpCharacterClass(
          isNegated: false,
          operands: [.strings([[0x61, 0x62, 0x63], [0x64], []]), .character(0x78)]))
  }

  @Test func negatedClassOfSingleStrings() throws {
    #expect(
      try characterClass("[^\\q{a|b}]", "v")
        == JSRegExpCharacterClass(
          isNegated: true, operands: [.strings([[0x61], [0x62]])]))
  }

  @Test func reservedPunctuatorEscapes() throws {
    #expect(
      try characterClass("[\\&\\-\\!]", "v")
        == JSRegExpCharacterClass(
          isNegated: false, operands: [.character(0x26), .character(0x2D), .character(0x21)]))
  }
}
