/// ClassSetCharacter (22.2.1) and its CharacterValue (22.2.1.7).
extension JSRegExpParser {
  /// ClassSetCharacter: a character that is not a ClassSetSyntaxCharacter and does not start a
  /// ClassSetReservedDoublePunctuator, `\` CharacterEscape, `\` ClassSetReservedPunctuator, or
  /// `\b`.
  mutating func parseClassSetCharacter() throws(JSRegExpSyntaxError) -> UInt32 {
    let start = position
    if consume("\\") {
      if consume("b") { return 0x08 }
      if let character = peek(), Self.isClassSetReservedPunctuator(character) {
        position += 1
        return character
      }
      if let value = try parseCharacterEscape() { return value }
      throw error("Invalid escape in character class", at: start)
    }
    guard let character = peek() else { throw error("Unterminated character class") }
    if Self.isClassSetSyntaxCharacter(character) {
      throw error("Invalid character in character class")
    }
    if peek(1) == character && Self.isClassSetReservedDoublePunctuatorCharacter(character) {
      throw error("Invalid set operation in character class")
    }
    position += 1
    return character
  }

  /// ClassSetSyntaxCharacter: one of `( ) [ ] { } / - \ |`.
  private static func isClassSetSyntaxCharacter(_ character: UInt32) -> Bool {
    Array("()[]{}/-\\|".unicodeScalars).contains { $0.value == character }
  }

  /// A character that, doubled, is a ClassSetReservedDoublePunctuator.
  private static func isClassSetReservedDoublePunctuatorCharacter(_ character: UInt32) -> Bool {
    Array("&!#$%*+,.:;<=>?@^`~".unicodeScalars).contains { $0.value == character }
  }

  /// ClassSetReservedPunctuator: one of ``& - ! # % , : ; < = > @ ` ~``.
  private static func isClassSetReservedPunctuator(_ character: UInt32) -> Bool {
    Array("&-!#%,:;<=>@`~".unicodeScalars).contains { $0.value == character }
  }
}
